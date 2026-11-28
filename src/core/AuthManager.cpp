#include "AuthManager.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QEventLoop>
#include <QFile>
#include <QHostAddress>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QPair>
#include <QProcessEnvironment>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QTcpSocket>
#include <QThread>
#include <QTimer>
#include <QUrl>
#include <QUrlQuery>

namespace {

const char kAuthorizePath[] = "/authorize";
const char kTokenPath[] = "/oauth/token";
const char kUserInfoPath[] = "/userinfo";
const char kRedirectPath[] = "/auth/auth0/callback";
const int kDefaultRedirectPort = 43713;
const int kHandoffDurationMs = 180000;
const int kLoopbackRetries = 4;
const int kLoopbackRetryDelayMs = 150;

QString envOr(const QProcessEnvironment &env, const char *name, const QString &fallback)
{
    const QString value = env.value(QString::fromLatin1(name)).trimmed();
    return value.isEmpty() ? fallback : value;
}

qint64 nowMs()
{
    return QDateTime::currentMSecsSinceEpoch();
}

QString normalizeAuth0Domain(QString value)
{
    value = value.trimmed();
    if (value.startsWith(QStringLiteral("https://"), Qt::CaseInsensitive)) {
        value.remove(0, 8);
    } else if (value.contains(QStringLiteral("://"))) {
        return {};
    }
    while (value.endsWith(QLatin1Char('/')))
        value.chop(1);
    if (value.isEmpty() || value.contains(QLatin1Char('/'))
        || value.contains(QLatin1Char('?')) || value.contains(QLatin1Char('#'))
        || value.contains(QLatin1Char('@')) || value.contains(QRegularExpression(QStringLiteral("\\s"))))
        return {};

    const QUrl url(QStringLiteral("https://") + value);
    if (!url.isValid() || url.host().isEmpty() || url.port(-1) != -1
        || !url.path().isEmpty() || !url.query().isEmpty() || !url.fragment().isEmpty())
        return {};
    return url.host().toLower();
}

QByteArray cleanJsonBlob(QByteArray bytes)
{
    bytes = bytes.trimmed();
    if (bytes.startsWith("\xEF\xBB\xBF"))
        bytes.remove(0, 3);
    if (bytes.startsWith("```")) {
        const int firstNewline = bytes.indexOf('\n');
        if (firstNewline >= 0)
            bytes = bytes.mid(firstNewline + 1);
        const int closingFence = bytes.lastIndexOf("```");
        if (closingFence >= 0)
            bytes = bytes.left(closingFence);
        bytes = bytes.trimmed();
    }
    return bytes;
}

QString jsonText(const QJsonValue &value)
{
    if (value.isString())
        return value.toString();
    if (value.isDouble()) {
        const double raw = value.toDouble();
        if (raw > 0 && raw <= 9.2e18)
            return QString::number(qulonglong(raw));
    }
    return {};
}

QStringList parseStringList(const QString &raw)
{
    QStringList result;
    for (const QString &part : raw.split(QRegularExpression(QStringLiteral("[,;\\s]+")),
                                         Qt::SkipEmptyParts)) {
        const QString value = part.trimmed();
        if (!value.isEmpty() && !result.contains(value))
            result << value;
    }
    return result;
}

QStringList parseStringList(const QJsonValue &value)
{
    if (value.isString())
        return parseStringList(value.toString());
    QStringList result;
    if (!value.isArray())
        return result;
    for (const QJsonValue &entry : value.toArray()) {
        const QString item = jsonText(entry).trimmed();
        if (!item.isEmpty() && !result.contains(item))
            result << item;
    }
    return result;
}

QString normalizeScope(const QString &raw)
{
    QString cleaned = raw;
    cleaned.replace(QLatin1Char(','), QLatin1Char(' '));
    cleaned.replace(QLatin1Char(';'), QLatin1Char(' '));
    QStringList scopes;
    for (const QString &piece : cleaned.split(QRegularExpression(QStringLiteral("\\s+")),
                                              Qt::SkipEmptyParts)) {
        const QString scope = piece.trimmed().toLower();
        if (!scope.isEmpty() && !scopes.contains(scope))
            scopes << scope;
    }
    // These are the minimum OIDC claims required to identify the user and
    // refresh the native public-client session. Extra configured scopes remain.
    for (const QString &required : {QStringLiteral("openid"), QStringLiteral("profile"),
                                    QStringLiteral("email"), QStringLiteral("offline_access")}) {
        if (!scopes.contains(required))
            scopes.prepend(required);
    }
    return scopes.join(QLatin1Char(' '));
}

QString buildForm(const QList<QPair<QString, QString>> &fields)
{
    QUrlQuery query;
    for (const auto &field : fields)
        query.addQueryItem(field.first, field.second);
    return query.toString(QUrl::FullyEncoded);
}

QString auth0BaseUrl(const QString &domain)
{
    return QStringLiteral("https://") + domain;
}

bool isInvalidRefreshCredential(const QJsonObject &tokenBody)
{
    const QString error = tokenBody.value(QStringLiteral("error")).toString().toLower();
    return error == QLatin1String("invalid_grant")
        || error == QLatin1String("invalid_refresh_token");
}

} // namespace

// ---------------------------------------------------------------------------
// Config
// ---------------------------------------------------------------------------

AuthManager::Config AuthManager::loadConfig()
{
    Config config;
    config.redirectPort = kDefaultRedirectPort;

    const QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    auto parseAuth0 = [](const QByteArray &bytes, QJsonObject *out) {
        const QByteArray json = cleanJsonBlob(bytes);
        if (json.isEmpty())
            return false;
        QJsonParseError parseError;
        const QJsonDocument doc = QJsonDocument::fromJson(json, &parseError);
        if (parseError.error != QJsonParseError::NoError || !doc.isObject())
            return false;
        const QJsonValue auth0Value = doc.object().value(QStringLiteral("auth0"));
        if (!auth0Value.isObject())
            return false;
        *out = auth0Value.toObject();
        return true;
    };

    QJsonObject auth0;
    bool embeddedPolicyAuthoritative = false;
#ifdef BSI_ENFORCE_EMBEDDED_AUTH
    if (!parseAuth0(embeddedAuthJson(), &auth0)) {
        config.setupHint = QStringLiteral("This release has no valid embedded Auth0 access policy. "
                                          "It cannot be unlocked with a local auth.json file.");
        return config;
    }
    config.sourceFile = QStringLiteral("embedded, locked Auth0 policy");
    embeddedPolicyAuthoritative = true;
#else
    const QByteArray zlpBlob = env.value(QStringLiteral("ZLP_AUTH_JSON")).toUtf8();
    const QByteArray bsicBlob = env.value(QStringLiteral("BSIC_AUTH_JSON")).toUtf8();
    if (parseAuth0(zlpBlob, &auth0)) {
        config.sourceFile = QStringLiteral("environment (ZLP_AUTH_JSON)");
    } else if (parseAuth0(bsicBlob, &auth0)) {
        config.sourceFile = QStringLiteral("environment (BSIC_AUTH_JSON)");
    } else {
        QStringList candidates;
        const QString envFile = env.value(QStringLiteral("BSIC_AUTH_FILE")).trimmed();
        if (!envFile.isEmpty())
            candidates << envFile;
        candidates << QCoreApplication::applicationDirPath() + QStringLiteral("/auth.json");
        candidates << QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
                       + QStringLiteral("/auth.json");

        for (const QString &path : candidates) {
            QFile file(path);
            if (!file.open(QIODevice::ReadOnly))
                continue;
            if (parseAuth0(file.readAll(), &auth0)) {
                config.sourceFile = path;
                file.close();
                break;
            }
            file.close();
        }
        if (config.sourceFile.isEmpty() && parseAuth0(embeddedAuthJson(), &auth0))
            config.sourceFile = QStringLiteral("embedded auth.json (build-time ZLP_AUTH_JSON)");
    }
#endif

    // A release trusts only its embedded policy. Development builds may use
    // environment overrides to make local Auth0 setup straightforward.
    const QProcessEnvironment settingsEnv = embeddedPolicyAuthoritative
                                                ? QProcessEnvironment()
                                                : env;
    config.domain = normalizeAuth0Domain(
        envOr(settingsEnv, "BSIC_AUTH0_DOMAIN", jsonText(auth0.value(QStringLiteral("domain")))));
    config.clientId = envOr(settingsEnv, "BSIC_AUTH0_CLIENT_ID",
                            jsonText(auth0.value(QStringLiteral("clientId")))).trimmed();
    config.connection = envOr(settingsEnv, "BSIC_AUTH0_CONNECTION",
                               jsonText(auth0.value(QStringLiteral("connection")))).trimmed();
    config.scope = normalizeScope(envOr(settingsEnv, "BSIC_AUTH0_SCOPE",
                                        jsonText(auth0.value(QStringLiteral("scope")))));

    const QString subjectsEnv = settingsEnv.value(QStringLiteral("BSIC_AUTH0_ALLOWED_SUBJECTS")).trimmed();
    config.allowedSubjects = subjectsEnv.isEmpty()
                                 ? parseStringList(auth0.value(QStringLiteral("allowedSubjects")))
                                 : parseStringList(subjectsEnv);

    const QString emailsEnv = settingsEnv.value(QStringLiteral("BSIC_AUTH0_ALLOWED_EMAILS")).trimmed();
    config.allowedEmails = emailsEnv.isEmpty()
                               ? parseStringList(auth0.value(QStringLiteral("allowedEmails")))
                               : parseStringList(emailsEnv);
    for (QString &email : config.allowedEmails)
        email = email.trimmed().toLower();
    config.allowedEmails.removeDuplicates();

    const QString portEnv = settingsEnv.value(QStringLiteral("BSIC_AUTH0_REDIRECT_PORT")).trimmed();
    bool portOk = false;
    const int portFromEnv = portEnv.toInt(&portOk);
    const int portFromFile = auth0.value(QStringLiteral("redirectPort")).toInt(kDefaultRedirectPort);
    config.redirectPort = (portOk && portFromEnv > 0 && portFromEnv < 65536)
                              ? portFromEnv
                              : (portFromFile > 0 && portFromFile < 65536
                                     ? portFromFile : kDefaultRedirectPort);
    config.redirectUri = QStringLiteral("http://127.0.0.1:%1/auth/auth0/callback")
                             .arg(config.redirectPort);

    if (config.domain.isEmpty()) {
        config.setupHint = QStringLiteral("Auth0 sign-in needs a tenant/custom domain (for example "
                                          "your-tenant.us.auth0.com). Set auth0.domain in auth.json "
                                          "or BSIC_AUTH0_DOMAIN.");
    } else if (config.clientId.isEmpty()) {
        config.setupHint = QStringLiteral("Auth0 sign-in needs the Native Application client ID. "
                                          "Set auth0.clientId in auth.json or BSIC_AUTH0_CLIENT_ID.");
    } else if (config.allowedSubjects.isEmpty() && config.allowedEmails.isEmpty()) {
        config.setupHint = QStringLiteral("No Auth0 access allowlist is configured. Add at least one "
                                          "Auth0 subject to auth0.allowedSubjects or a verified email "
                                          "to auth0.allowedEmails.");
    } else {
        config.configured = true;
        config.setupHint = QStringLiteral("Auth0 sign-in configured (%1; %2 allowlist entr%3)")
                               .arg(config.sourceFile.isEmpty() ? QStringLiteral("environment")
                                                                : config.sourceFile)
                               .arg(config.allowedSubjects.size() + config.allowedEmails.size())
                               .arg(config.allowedSubjects.size() + config.allowedEmails.size() == 1
                                        ? QStringLiteral("y") : QStringLiteral("ies"));
    }

#ifdef BSI_ENFORCE_EMBEDDED_AUTH
    if (!config.configured) {
        config.setupHint = QStringLiteral("The embedded release Auth0 policy is incomplete: provide "
                                          "auth0.domain, auth0.clientId, and at least one "
                                          "auth0.allowedSubjects or auth0.allowedEmails entry.");
    }
#endif
    return config;
}

QByteArray AuthManager::embeddedAuthJson()
{
    QFile file(QStringLiteral(":/bsic_auth/auth.json"));
    if (!file.open(QIODevice::ReadOnly))
        return {};
    return file.readAll();
}

// ---------------------------------------------------------------------------
// Construction / state
// ---------------------------------------------------------------------------

AuthManager::AuthManager(QObject *parent)
    : AuthManager(QString(), parent)
{
}

AuthManager::AuthManager(const QString &sessionDataDir, QObject *parent)
    : QObject(parent)
    , m_config(loadConfig())
    , m_store(sessionDataDir)
{
    // Do not try old provider credentials against the Auth0 tenant. Auth0
    // sessions also bind to the configured issuer so a tenant change requires
    // a fresh interactive sign-in.
    if (m_store.hasSaved() && !sessionMatchesConfiguredIssuer(m_store.identity()))
        m_store.clear();

    if (m_store.hasSaved())
        emit sessionChanged();

    if (!m_config.configured) {
        setNote(m_config.setupHint, QStringLiteral("bad"));
    } else if (m_store.hasSaved()) {
        setBusy(true);
        setProgress(0, true);
        setNote(QStringLiteral("Checking your current Auth0 account and access…"), QString());
        QTimer::singleShot(0, this, [this] { recheckSavedSession(false); });
    } else {
        setNote(QStringLiteral("Sign in with Auth0 to verify your access."), QString());
    }
}

bool AuthManager::hasSavedSession() const
{
    return m_store.hasSaved();
}

QVariantMap AuthManager::savedUser() const
{
    return m_store.identity();
}

QString AuthManager::savedMeta() const
{
    if (!m_store.hasSaved())
        return {};
    const QString at = m_store.signedInAt();
    if (at.isEmpty())
        return QStringLiteral("Access verified on this PC.");
    const QDateTime when = QDateTime::fromString(at, Qt::ISODate);
    return QStringLiteral("Last verified %1").arg(
        when.isValid() ? when.toLocalTime().toString(QStringLiteral("yyyy-MM-dd"))
                       : QStringLiteral("on this PC"));
}

bool AuthManager::sessionMatchesConfiguredIssuer(const QVariantMap &identity) const
{
    return identity.value(QStringLiteral("Provider")).toString() == QLatin1String("auth0")
        && identity.value(QStringLiteral("Auth0Domain")).toString().compare(
               m_config.domain, Qt::CaseInsensitive) == 0
        && !m_config.domain.isEmpty();
}

void AuthManager::setNote(const QString &text, const QString &kind)
{
    if (m_note == text && m_noteKind == kind)
        return;
    m_note = text;
    m_noteKind = kind;
    emit noteChanged();
}

void AuthManager::setProgress(qreal value, bool indeterminate)
{
    if (qFuzzyCompare(m_progress + 1, value + 1) && m_progressIndeterminate == indeterminate)
        return;
    m_progress = value;
    m_progressIndeterminate = indeterminate;
    emit progressChanged();
}

void AuthManager::setBusy(bool busy)
{
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

void AuthManager::setAuthorized(bool on)
{
    if (m_authorized == on)
        return;
    m_authorized = on;
    emit authorizedChanged();
}

bool AuthManager::allowedByPolicy(const Config &config, const QString &subject,
                                  const QString &email, bool emailVerified,
                                  QString *accessVia)
{
    const QString cleanSubject = subject.trimmed();
    if (!cleanSubject.isEmpty() && config.allowedSubjects.contains(cleanSubject)) {
        if (accessVia)
            *accessVia = QStringLiteral("subject");
        return true;
    }
    const QString cleanEmail = email.trimmed().toLower();
    if (emailVerified && !cleanEmail.isEmpty() && config.allowedEmails.contains(cleanEmail)) {
        if (accessVia)
            *accessVia = QStringLiteral("verified email");
        return true;
    }
    if (accessVia)
        accessVia->clear();
    return false;
}

// ---------------------------------------------------------------------------
// OAuth PKCE + Auth0 authorize URL
// ---------------------------------------------------------------------------

QString AuthManager::pkceVerifier()
{
    QByteArray raw(32, Qt::Uninitialized);
    for (int i = 0; i < raw.size(); ++i)
        raw[i] = char(QRandomGenerator::global()->generate() & 0xff);
    return QString::fromLatin1(raw.toBase64(QByteArray::Base64UrlEncoding
                                            | QByteArray::OmitTrailingEquals));
}

QString AuthManager::pkceChallenge(const QString &verifier)
{
    const QByteArray hash = QCryptographicHash::hash(verifier.toUtf8(), QCryptographicHash::Sha256);
    return QString::fromLatin1(hash.toBase64(QByteArray::Base64UrlEncoding
                                             | QByteArray::OmitTrailingEquals));
}

QString AuthManager::randomHex(int bytes)
{
    if (bytes <= 0)
        return {};
    QByteArray raw(bytes, Qt::Uninitialized);
    for (int i = 0; i < raw.size(); ++i)
        raw[i] = char(QRandomGenerator::global()->generate() & 0xff);
    return QString::fromLatin1(raw.toHex());
}

QString AuthManager::authorizeUrl(const QString &state, const QString &challenge) const
{
    if (m_config.domain.isEmpty())
        return {};
    QUrl url(auth0BaseUrl(m_config.domain) + QLatin1String(kAuthorizePath));
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("response_type"), QStringLiteral("code"));
    query.addQueryItem(QStringLiteral("client_id"), m_config.clientId);
    query.addQueryItem(QStringLiteral("redirect_uri"), m_config.redirectUri);
    query.addQueryItem(QStringLiteral("scope"), m_config.scope);
    query.addQueryItem(QStringLiteral("state"), state);
    query.addQueryItem(QStringLiteral("code_challenge"), challenge);
    query.addQueryItem(QStringLiteral("code_challenge_method"), QStringLiteral("S256"));
    if (!m_config.connection.isEmpty())
        query.addQueryItem(QStringLiteral("connection"), m_config.connection);
    url.setQuery(query);
    return url.toString(QUrl::FullyEncoded);
}

void AuthManager::readCode(const QString &input, QString &code, QString &state)
{
    code.clear();
    state.clear();
    const QString clean = input.trimmed();
    if (clean.isEmpty())
        return;

    QString queryText;
    if (clean.contains(QLatin1String("://"))) {
        const QUrl url(clean);
        queryText = url.query(QUrl::FullyEncoded);
    } else {
        queryText = clean;
        if (queryText.startsWith(QLatin1Char('?')) || queryText.startsWith(QLatin1Char('#')))
            queryText.remove(0, 1);
    }

    if (!queryText.contains(QLatin1Char('='))) {
        // Retained as a parsing convenience only. completeAuth0 always
        // requires the matching state parameter, so a bare code cannot finish.
        code = clean;
        return;
    }

    const QUrlQuery query(queryText);
    for (const auto &item : query.queryItems(QUrl::FullyDecoded)) {
        if (item.first == QLatin1String("code"))
            code = item.second;
        else if (item.first == QLatin1String("state"))
            state = item.second;
    }
}

// ---------------------------------------------------------------------------
// HTTP (synchronous on the GUI thread, with a hard timeout)
// ---------------------------------------------------------------------------

AuthManager::HttpAnswer AuthManager::httpGet(const QString &url, const QString &bearer)
{
    HttpAnswer out;
    QNetworkRequest request { QUrl(url) };
    request.setHeader(QNetworkRequest::UserAgentHeader,
                      QStringLiteral("BSI-Customizer/4.0 (Auth0 sign-in)"));
    request.setRawHeader("Accept", "application/json");
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::ManualRedirectPolicy);
    if (!bearer.isEmpty())
        request.setRawHeader("Authorization", ("Bearer " + bearer).toUtf8());

    QNetworkReply *reply = m_nam.get(request);
    QEventLoop loop;
    QTimer timeout;
    timeout.setSingleShot(true);
    connect(&timeout, &QTimer::timeout, &loop, [&]() { reply->abort(); });
    connect(reply, &QNetworkReply::finished, &loop, [&]() { loop.quit(); });
    if (!reply->isFinished()) {
        timeout.start(20000);
        loop.exec();
        timeout.stop();
    }

    out.status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    out.body = reply->readAll();
    if (out.status == 0)
        out.error = reply->errorString();
    reply->deleteLater();
    return out;
}

AuthManager::HttpAnswer AuthManager::httpPostForm(const QString &url, const QByteArray &form)
{
    HttpAnswer out;
    QNetworkRequest request { QUrl(url) };
    request.setHeader(QNetworkRequest::UserAgentHeader,
                      QStringLiteral("BSI-Customizer/4.0 (Auth0 sign-in)"));
    request.setHeader(QNetworkRequest::ContentTypeHeader,
                      QStringLiteral("application/x-www-form-urlencoded"));
    request.setRawHeader("Accept", "application/json");
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::ManualRedirectPolicy);

    QNetworkReply *reply = m_nam.post(request, form);
    QEventLoop loop;
    QTimer timeout;
    timeout.setSingleShot(true);
    connect(&timeout, &QTimer::timeout, &loop, [&]() { reply->abort(); });
    connect(reply, &QNetworkReply::finished, &loop, [&]() { loop.quit(); });
    if (!reply->isFinished()) {
        timeout.start(20000);
        loop.exec();
        timeout.stop();
    }

    out.status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    out.body = reply->readAll();
    if (out.status == 0)
        out.error = reply->errorString();
    reply->deleteLater();
    return out;
}

QString AuthManager::mapAuth0TokenError(int status, const QByteArray &body,
                                        const QString &redirectUri, const QString &scope)
{
    QJsonParseError parseError;
    const QJsonDocument doc = QJsonDocument::fromJson(body, &parseError);
    const QJsonObject tokenBody = doc.object();
    const QString detail = tokenBody.value(QStringLiteral("error_description")).toString();
    const QString error = tokenBody.value(QStringLiteral("error")).toString();
    const QString desc = (detail + QLatin1Char(' ') + error + QLatin1Char(' ')
                          + QString::fromUtf8(body)).toLower();

    if (status == 0)
        return QStringLiteral("Auth0 could not be reached. Check the network connection and try again.");
    if (desc.contains(QLatin1String("redirect_uri")) || desc.contains(QLatin1String("callback")))
        return QStringLiteral("Auth0 rejected the callback URL. Add this exact URL to the Native "
                              "Application's Allowed Callback URLs: %1")
            .arg(redirectUri);
    if (desc.contains(QLatin1String("invalid_client"))
        || desc.contains(QLatin1String("unauthorized_client")))
        return QStringLiteral("Auth0 rejected the client. Check auth0.domain and auth0.clientId, "
                              "and confirm the application is configured as a Native application "
                              "using PKCE. Do not add a client secret to this desktop app.");
    if (desc.contains(QLatin1String("code_verifier"))
        || desc.contains(QLatin1String("code verifier"))
        || desc.contains(QLatin1String("pkce"))
        || desc.contains(QLatin1String("challenge")))
        return QStringLiteral("The one-time authorization code and PKCE proof did not match. "
                              "Start a fresh Auth0 sign-in.");
    if (desc.contains(QLatin1String("invalid_grant"))
        || desc.contains(QLatin1String("invalid_refresh_token"))
        || desc.contains(QLatin1String("expired")))
        return QStringLiteral("The one-time code or saved refresh token has expired or was already "
                              "used. Start a fresh Auth0 sign-in.");
    if (desc.contains(QLatin1String("offline_access")) || desc.contains(QLatin1String("scope")))
        return QStringLiteral("Auth0 did not allow the requested scopes (%1). Enable the "
                              "offline_access/Refresh Token grant for the Native Application, then "
                              "try again.")
            .arg(scope);
    if (!detail.isEmpty())
        return QStringLiteral("Auth0 refused the sign-in: ") + detail;
    return QStringLiteral("Auth0 refused the token request (HTTP %1). Start a fresh sign-in.")
        .arg(status);
}

// ---------------------------------------------------------------------------
// Branded loopback result page
// ---------------------------------------------------------------------------

QString AuthManager::callbackPage(bool success, const QString &title, const QString &detail) const
{
    const QString accent = success ? QStringLiteral("#3ddc97") : QStringLiteral("#ff6b6b");
    const QString mark = success ? QStringLiteral("&#10003;") : QStringLiteral("&#33;");
    QString page;
    page += QStringLiteral(
        "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">"
        "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
        "<title>BSI Customizer - Auth0 sign-in</title><style>"
        "body{margin:0;min-height:100vh;display:grid;place-items:center;background:#02050a;"
        "font:15px/1.6 'Segoe UI',system-ui,sans-serif;color:#e8f0ff}"
        ".card{max-width:520px;margin:24px;padding:32px 30px;border-radius:20px;text-align:center;"
        "background:linear-gradient(160deg,rgba(20,32,58,.96),rgba(8,14,26,.96));"
        "border:1px solid rgba(120,170,255,.18);box-shadow:0 30px 80px rgba(0,0,0,.55)}"
        ".mark{width:64px;height:64px;margin:0 auto 18px;border-radius:50%;display:grid;place-items:center;"
        "font-size:30px;color:#02050a;background:");
    page += accent;
    page += QStringLiteral(";box-shadow:0 0 0 10px ");
    page += accent;
    page += QStringLiteral(
        "22}"
        "h1{margin:0 0 8px;font-size:21px;letter-spacing:.2px}p{margin:0 0 18px;color:#a9bde0}"
        "small{color:#7f92b5}</style></head><body><div class=\"card\">"
        "<div class=\"mark\">");
    page += mark;
    page += QStringLiteral("</div><h1>");
    page += title.toHtmlEscaped();
    page += QStringLiteral("</h1><p>");
    page += detail.toHtmlEscaped();
    page += QStringLiteral(
        "</p>"
        "<small>You can close this tab and go back to BSI Customizer.</small>"
        "</div><script>setTimeout(function(){try{window.close()}catch(e){}},1200);</script>"
        "</body></html>");
    return page;
}

// ---------------------------------------------------------------------------
// Loopback listener
// ---------------------------------------------------------------------------

bool AuthManager::startLoopback(QString *error)
{
    stopLoopback();
    for (int attempt = 0; attempt < kLoopbackRetries; ++attempt) {
        auto *server = new QTcpServer(this);
        if (server->listen(QHostAddress::LocalHost, quint16(m_config.redirectPort))) {
            m_loopback = server;
            connect(server, &QTcpServer::newConnection, this, [this, server]() {
                while (server->hasPendingConnections()) {
                    QTcpSocket *socket = server->nextPendingConnection();
                    socket->setParent(this);
                    connect(socket, &QTcpSocket::disconnected, socket, &QObject::deleteLater);
                    connect(socket, &QTcpSocket::readyRead, this, [this, socket]() {
                        if (socket->property("bsiResponded").toBool())
                            return;
                        socket->setProperty("bsiResponded", true);
                        const QByteArray request = socket->readAll();
                        const int lineEnd = request.indexOf("\r\n");
                        const QByteArray line = request.left(lineEnd > 0 ? lineEnd : request.size());
                        const QList<QByteArray> parts = line.split(' ');
                        QString path;
                        QString query;
                        if (parts.size() >= 2) {
                            const QUrl url = QUrl::fromEncoded(parts.at(1));
                            path = url.path();
                            query = url.query(QUrl::FullyEncoded);
                        }
                        const QByteArray body = handleCallback(path, query).toUtf8();
                        QByteArray response;
                        response += "HTTP/1.1 200 OK\r\n";
                        response += "Content-Type: text/html; charset=utf-8\r\n";
                        response += "Cache-Control: no-store\r\n";
                        response += "Pragma: no-cache\r\n";
                        response += "Connection: close\r\n";
                        response += "Content-Length: " + QByteArray::number(body.size()) + "\r\n\r\n";
                        response += body;
                        socket->write(response);
                        socket->disconnectFromHost();
                    });
                }
            });
            return true;
        }
        const QString why = server->errorString();
        server->deleteLater();
        if (error)
            *error = why;
        QThread::msleep(kLoopbackRetryDelayMs);
    }
    return false;
}

void AuthManager::stopLoopback()
{
    QTcpServer *server = m_loopback;
    m_loopback = nullptr;
    if (!server)
        return;
    server->close();
    server->deleteLater();
}

QString AuthManager::handleCallback(const QString &path, const QString &query)
{
    const QUrlQuery params(query);
    if (path == QLatin1String("/auth/auth0/ping"))
        return QStringLiteral("<!doctype html><title>bsi</title>bsi-customizer");
    if (path != QLatin1String(kRedirectPath))
        return callbackPage(false, QStringLiteral("Not the sign-in page"),
                            QStringLiteral("This local helper only handles the Auth0 callback."));

    if (!m_handoff.active)
        return callbackPage(false, QStringLiteral("Sign-in expired"),
                            QStringLiteral("Return to BSI Customizer and start a fresh Auth0 sign-in."));
    if (nowMs() >= m_handoff.deadlineMs) {
        Auth0Profile profile;
        profile.message = QStringLiteral("The Auth0 sign-in timed out. Start a fresh sign-in.");
        const QString page = callbackPage(false, QStringLiteral("Sign-in expired"), profile.message);
        finishHandoff(profile);
        return page;
    }

    const QString returnedState = params.queryItemValue(QStringLiteral("state"));
    if (returnedState.isEmpty() || returnedState != m_handoff.state)
        return callbackPage(false, QStringLiteral("Sign-in could not be matched"),
                            QStringLiteral("The callback state did not match this sign-in. "
                                           "Return to the app and start again."));

    if (params.hasQueryItem(QStringLiteral("error"))) {
        const QString raw = params.queryItemValue(QStringLiteral("error"));
        const QString detail = raw == QLatin1String("access_denied")
                                   ? QStringLiteral("You cancelled the Auth0 sign-in.")
                                   : (params.queryItemValue(QStringLiteral("error_description")).isEmpty()
                                          ? QStringLiteral("Auth0 returned an authorization error.")
                                          : params.queryItemValue(QStringLiteral("error_description")));
        Auth0Profile profile;
        profile.message = detail;
        const QString page = callbackPage(false, QStringLiteral("Auth0 sign-in stopped"), detail);
        finishHandoff(profile);
        return page;
    }

    const QString fullUrl = m_config.redirectUri + QLatin1Char('?') + query;
    const Auth0Profile profile = completeAuth0(fullUrl);
    QString page;
    if (profile.ok) {
        const QString name = profile.identity.value(QStringLiteral("DisplayName")).toString();
        page = callbackPage(true,
                            QStringLiteral("Signed in") + (name.isEmpty()
                                ? QString() : QStringLiteral(" as ") + name),
                            QStringLiteral("BSI Customizer verified your access and is ready."));
    } else {
        page = callbackPage(false, QStringLiteral("That sign-in did not finish"), profile.message);
    }
    finishHandoff(profile);
    return page;
}

// ---------------------------------------------------------------------------
// Auth0 flow
// ---------------------------------------------------------------------------

QVariantMap AuthManager::startAuth0()
{
    QVariantMap begin;
    if (m_busy) {
        begin.insert(QStringLiteral("ok"), false);
        begin.insert(QStringLiteral("message"),
                     QStringLiteral("A sign-in is already running. Finish it in the browser first."));
        return begin;
    }
    if (!m_config.configured) {
        const QString message = m_config.setupHint;
        begin.insert(QStringLiteral("ok"), false);
        begin.insert(QStringLiteral("Listener"), QStringLiteral("none"));
        begin.insert(QStringLiteral("message"), message);
        setNote(message, QStringLiteral("bad"));
        setProgress(0, false);
        emit signInFinished(false, message);
        return begin;
    }

    setBusy(true);
    setProgress(0, true);
    const QString verifier = pkceVerifier();
    const QString state = randomHex(32);
    QString error;
    const bool listening = startLoopback(&error);

    m_handoff.active = true;
    m_handoff.state = state;
    m_handoff.verifier = verifier;
    m_handoff.deadlineMs = nowMs() + kHandoffDurationMs;

    const QString url = authorizeUrl(state, pkceChallenge(verifier));
    begin.insert(QStringLiteral("ok"), true);
    begin.insert(QStringLiteral("Url"), url);
    begin.insert(QStringLiteral("State"), state);
    begin.insert(QStringLiteral("Redirect"), m_config.redirectUri);
    begin.insert(QStringLiteral("Port"), m_config.redirectPort);
    begin.insert(QStringLiteral("Listener"), listening ? QStringLiteral("loopback")
                                                       : QStringLiteral("manual"));
    begin.insert(QStringLiteral("Manual"), !listening);

    if (!listening) {
        const QString reason = QStringLiteral(
                                  "The sign-in helper port (127.0.0.1:%1) could not be opened on "
                                  "this PC%2. Another BSI Customizer instance or local security "
                                  "software may be using it.")
                                  .arg(m_config.redirectPort)
                                  .arg(error.isEmpty() ? QString() : QStringLiteral(" (%1)").arg(error));
        begin.insert(QStringLiteral("localIssue"), QStringLiteral("EADDRINUSE"));
        begin.insert(QStringLiteral("Reason"), reason);
        begin.insert(QStringLiteral("message"),
                     reason + QStringLiteral(" Finish in the browser and paste the full callback "
                                             "URL, including its state, into the app."));
        setNote(begin.value(QStringLiteral("message")).toString(), QStringLiteral("bad"));
    } else {
        begin.insert(QStringLiteral("message"),
                     QStringLiteral("Finish the Auth0 sign-in in the browser window that just "
                                    "opened; the app will pick it up automatically."));
        setNote(QStringLiteral("Authorize in Auth0 in the browser window that just opened. This "
                               "card closes automatically when Auth0 returns to the app."), QString());
    }

    QTimer::singleShot(kHandoffDurationMs, this, [this, state]() {
        if (!m_handoff.active || m_handoff.state != state || nowMs() < m_handoff.deadlineMs)
            return;
        Auth0Profile expired;
        expired.message = QStringLiteral("The Auth0 sign-in timed out. Start a fresh sign-in.");
        finishHandoff(expired);
    });

    QDesktopServices::openUrl(QUrl(url));
    return begin;
}

QVariantMap AuthManager::completeManual(const QString &urlOrCode)
{
    QVariantMap out;
    const QString link = urlOrCode.trimmed();
    if (link.isEmpty()) {
        out.insert(QStringLiteral("ok"), false);
        out.insert(QStringLiteral("message"),
                   QStringLiteral("Paste the complete Auth0 callback URL, including its state."));
        setNote(out.value(QStringLiteral("message")).toString(), QStringLiteral("bad"));
        return out;
    }
    if (!m_handoff.active || nowMs() >= m_handoff.deadlineMs) {
        Auth0Profile expired;
        expired.message = QStringLiteral("There is no active Auth0 sign-in, or it has timed out. "
                                         "Start a fresh sign-in.");
        if (m_handoff.active)
            finishHandoff(expired);
        else
            setNote(expired.message, QStringLiteral("bad"));
        out.insert(QStringLiteral("ok"), false);
        out.insert(QStringLiteral("message"), expired.message);
        return out;
    }

    setBusy(true);
    setProgress(0, true);
    setNote(QStringLiteral("Finishing the Auth0 sign-in…"), QString());
    const Auth0Profile profile = completeAuth0(link);
    out.insert(QStringLiteral("ok"), profile.ok);
    out.insert(QStringLiteral("message"), profile.ok
                   ? QStringLiteral("Auth0 sign-in verified.") : profile.message);
    finishHandoff(profile);
    return out;
}

AuthManager::Auth0Profile AuthManager::completeAuth0(const QString &urlOrCode)
{
    Auth0Profile profile;
    if (!m_config.configured) {
        profile.message = QStringLiteral("Auth0 sign-in is not configured in this build.");
        return profile;
    }
    if (!m_handoff.active || nowMs() >= m_handoff.deadlineMs) {
        profile.message = QStringLiteral("The Auth0 sign-in attempt expired. Start a fresh sign-in.");
        return profile;
    }

    QString code;
    QString state;
    readCode(urlOrCode, code, state);
    if (code.isEmpty()) {
        profile.message = QStringLiteral("That callback URL does not contain an authorization code.");
        return profile;
    }
    if (state.isEmpty() || m_handoff.state.isEmpty() || state != m_handoff.state) {
        profile.message = QStringLiteral("The callback state did not match this one-time Auth0 "
                                         "sign-in. Start a fresh attempt.");
        return profile;
    }

    const QString tokenUrl = auth0BaseUrl(m_config.domain) + QLatin1String(kTokenPath);
    const QList<QPair<QString, QString>> fields {
        { QStringLiteral("client_id"), m_config.clientId },
        { QStringLiteral("grant_type"), QStringLiteral("authorization_code") },
        { QStringLiteral("code"), code },
        { QStringLiteral("redirect_uri"), m_config.redirectUri },
        { QStringLiteral("code_verifier"), m_handoff.verifier },
    };
    const HttpAnswer token = httpPostForm(tokenUrl, buildForm(fields).toUtf8());
    QJsonParseError parseError;
    const QJsonObject tokenBody = QJsonDocument::fromJson(token.body, &parseError).object();
    const QString accessToken = tokenBody.value(QStringLiteral("access_token")).toString();
    if (token.status != 200 || accessToken.isEmpty()) {
        profile.message = mapAuth0TokenError(token.status, token.body, m_config.redirectUri,
                                             m_config.scope);
        return profile;
    }

    const QString userInfoUrl = auth0BaseUrl(m_config.domain) + QLatin1String(kUserInfoPath);
    const HttpAnswer userInfo = httpGet(userInfoUrl, accessToken);
    const QJsonObject user = QJsonDocument::fromJson(userInfo.body, &parseError).object();
    const QString subject = user.value(QStringLiteral("sub")).toString().trimmed();
    if (userInfo.status != 200 || subject.isEmpty()) {
        profile.message = userInfo.status == 0
                              ? (userInfo.error.isEmpty()
                                     ? QStringLiteral("Auth0 could not return the signed-in identity.")
                                     : QStringLiteral("Auth0 could not be reached: %1").arg(userInfo.error))
                              : QStringLiteral("Auth0 could not verify the signed-in identity (HTTP %1).")
                                    .arg(userInfo.status);
        return profile;
    }

    const QString email = user.value(QStringLiteral("email")).toString().trimmed();
    const bool emailVerified = user.value(QStringLiteral("email_verified")).toBool();
    QString accessVia;
    if (!allowedByPolicy(m_config, subject, email, emailVerified, &accessVia)) {
        profile.message = !email.isEmpty() && !emailVerified
                              ? QStringLiteral("Auth0 verified the account, but its email is not "
                                               "verified and the account is not on the subject allowlist.")
                              : QStringLiteral("This Auth0 account is not on the configured access "
                                               "allowlist. Ask an administrator to add its subject "
                                               "or verified email.");
        return profile;
    }

    const QString username = user.value(QStringLiteral("nickname")).toString();
    const QString displayName = !user.value(QStringLiteral("name")).toString().trimmed().isEmpty()
                                    ? user.value(QStringLiteral("name")).toString().trimmed()
                                    : (!username.isEmpty() ? username
                                                           : (!email.isEmpty() ? email : subject));
    QVariantMap identity;
    identity.insert(QStringLiteral("Id"), subject);
    identity.insert(QStringLiteral("Subject"), subject);
    identity.insert(QStringLiteral("Username"), username);
    identity.insert(QStringLiteral("DisplayName"), displayName);
    identity.insert(QStringLiteral("Email"), email);
    identity.insert(QStringLiteral("EmailVerified"), emailVerified);
    identity.insert(QStringLiteral("AvatarUrl"), user.value(QStringLiteral("picture")).toString());
    identity.insert(QStringLiteral("Provider"), QStringLiteral("auth0"));
    identity.insert(QStringLiteral("Auth0Domain"), m_config.domain);
    identity.insert(QStringLiteral("AccessVia"), accessVia);
    identity.insert(QStringLiteral("LinkedAt"), QDateTime::currentDateTimeUtc().toString(Qt::ISODate));

    profile.ok = true;
    profile.identity = identity;
    profile.refreshToken = tokenBody.value(QStringLiteral("refresh_token")).toString();
    return profile;
}

void AuthManager::finishHandoff(const Auth0Profile &profile)
{
    const bool wasActive = m_handoff.active;
    m_handoff = Handoff();
    stopLoopback();

    if (profile.ok) {
        m_user = profile.identity;
        emit userChanged();

        QString saveError;
        const bool identitySaved = m_store.saveIdentity(profile.identity, &saveError);
        QString credentialError;
        const bool credentialSaved = identitySaved && !profile.refreshToken.isEmpty()
                                     && m_store.saveRefreshToken(profile.refreshToken,
                                                                 &credentialError);
        if (!credentialSaved)
            m_store.clearRefreshToken();
        if (!identitySaved)
            m_store.clear();

        QString message = QStringLiteral("Auth0 sign-in verified. Your configured access was confirmed.");
        if (identitySaved && !credentialSaved)
            message = QStringLiteral("Signed in for this run. Auth0 did not provide a refresh token "
                                     "or secure session storage was unavailable, so sign in again "
                                     "next time.");
        else if (!identitySaved)
            message = QStringLiteral("Signed in for this run, but the local session could not be "
                                     "saved (%1). Sign in again next time.").arg(saveError);

        emit sessionChanged();
        setBusy(false);
        setProgress(100, false);
        setNote(message, identitySaved && credentialSaved ? QStringLiteral("good") : QString());
        setAuthorized(true);
        emit signInFinished(true, QStringLiteral("Auth0 sign-in verified."));
        return;
    }

    setBusy(false);
    setProgress(0, false);
    if (!profile.message.isEmpty())
        setNote(profile.message, QStringLiteral("bad"));
    else if (wasActive)
        setNote(QStringLiteral("The Auth0 sign-in did not finish. Start a fresh attempt."),
                QStringLiteral("bad"));
    emit signInFinished(false, profile.message);
}

void AuthManager::cancelAuth0()
{
    m_handoff = Handoff();
    stopLoopback();
    setBusy(false);
    setProgress(0, false);
    setNote(QStringLiteral("Auth0 sign-in cancelled."), QString());
}

bool AuthManager::recheckSavedSession(bool interactiveIfCredentialMissing)
{
    if (!m_config.configured) {
        setBusy(false);
        setProgress(0, false);
        setNote(m_config.setupHint, QStringLiteral("bad"));
        return false;
    }
    if (!m_store.hasSaved()) {
        setBusy(false);
        setProgress(0, false);
        return false;
    }
    if (!sessionMatchesConfiguredIssuer(m_store.identity())) {
        m_store.clear();
        emit sessionChanged();
        setBusy(false);
        setProgress(0, false);
        setNote(QStringLiteral("The saved session belongs to a different identity provider. "
                               "Sign in with Auth0 again."), QStringLiteral("bad"));
        if (interactiveIfCredentialMissing)
            startAuth0();
        return false;
    }

    setAuthorized(false);
    setBusy(true);
    setProgress(0, true);
    QString credentialError;
    const QString oldRefreshToken = m_store.refreshToken(&credentialError);
    if (oldRefreshToken.isEmpty()) {
        setBusy(false);
        setProgress(0, false);
        setNote(QStringLiteral("The saved Auth0 sign-in cannot be checked securely. Sign in again "
                               "to verify your current access."), QStringLiteral("bad"));
        if (interactiveIfCredentialMissing)
            startAuth0();
        return false;
    }

    const QString tokenUrl = auth0BaseUrl(m_config.domain) + QLatin1String(kTokenPath);
    const QList<QPair<QString, QString>> fields {
        { QStringLiteral("client_id"), m_config.clientId },
        { QStringLiteral("grant_type"), QStringLiteral("refresh_token") },
        { QStringLiteral("refresh_token"), oldRefreshToken },
    };
    const HttpAnswer token = httpPostForm(tokenUrl, buildForm(fields).toUtf8());
    QJsonParseError parseError;
    const QJsonObject tokenBody = QJsonDocument::fromJson(token.body, &parseError).object();
    const QString accessToken = tokenBody.value(QStringLiteral("access_token")).toString();
    if (token.status != 200 || accessToken.isEmpty()) {
        if (isInvalidRefreshCredential(tokenBody)) {
            m_store.clear();
            emit sessionChanged();
        }
        setBusy(false);
        setProgress(0, false);
        const QString detail = token.status == 0
                                   ? (token.error.isEmpty()
                                          ? QStringLiteral("Auth0 could not be reached.")
                                          : token.error)
                                   : mapAuth0TokenError(token.status, token.body, m_config.redirectUri,
                                                        m_config.scope);
        setNote(QStringLiteral("Current Auth0 access could not be verified; the tool remains locked. "
                               "%1").arg(detail), QStringLiteral("bad"));
        emit signInFinished(false, detail);
        return false;
    }

    // Auth0 refresh-token rotation can invalidate the old token immediately.
    // Persist a replacement before the next network call; otherwise retain the
    // old token when the tenant does not rotate refresh tokens.
    const QString rotatedToken = tokenBody.value(QStringLiteral("refresh_token")).toString();
    const QString tokenToSave = rotatedToken.isEmpty() ? oldRefreshToken : rotatedToken;
    QString tokenSaveError;
    const bool refreshSaved = m_store.saveRefreshToken(tokenToSave, &tokenSaveError);
    if (!refreshSaved)
        m_store.clearRefreshToken();

    const QString userInfoUrl = auth0BaseUrl(m_config.domain) + QLatin1String(kUserInfoPath);
    const HttpAnswer userInfo = httpGet(userInfoUrl, accessToken);
    const QJsonObject user = QJsonDocument::fromJson(userInfo.body, &parseError).object();
    const QVariantMap savedIdentity = m_store.identity();
    const QString savedSubject = savedIdentity.value(QStringLiteral("Subject")).toString();
    const QString subject = user.value(QStringLiteral("sub")).toString().trimmed();
    if (userInfo.status != 200 || subject.isEmpty() || subject != savedSubject) {
        if (userInfo.status == 401 || (userInfo.status == 200 && subject != savedSubject)) {
            m_store.clear();
            emit sessionChanged();
        }
        setBusy(false);
        setProgress(0, false);
        setNote(userInfo.status == 0
                    ? QStringLiteral("Auth0 could not be reached to verify this account; the tool "
                                     "remains locked.")
                    : QStringLiteral("Auth0 could not verify the saved identity. Sign in again; "
                                     "the tool remains locked."),
                QStringLiteral("bad"));
        emit signInFinished(false, note());
        return false;
    }

    const QString email = user.value(QStringLiteral("email")).toString().trimmed();
    const bool emailVerified = user.value(QStringLiteral("email_verified")).toBool();
    QString accessVia;
    if (!allowedByPolicy(m_config, subject, email, emailVerified, &accessVia)) {
        m_store.clear();
        emit sessionChanged();
        setBusy(false);
        setProgress(0, false);
        setNote(QStringLiteral("This Auth0 account no longer passes the configured access "
                               "allowlist. The tool remains locked."), QStringLiteral("bad"));
        emit signInFinished(false, note());
        return false;
    }

    QVariantMap identity = savedIdentity;
    const QString username = user.value(QStringLiteral("nickname")).toString();
    const QString name = user.value(QStringLiteral("name")).toString().trimmed();
    identity.insert(QStringLiteral("Id"), subject);
    identity.insert(QStringLiteral("Subject"), subject);
    identity.insert(QStringLiteral("Username"), username);
    identity.insert(QStringLiteral("DisplayName"), !name.isEmpty()
                        ? name : (!username.isEmpty() ? username : (!email.isEmpty() ? email : subject)));
    identity.insert(QStringLiteral("Email"), email);
    identity.insert(QStringLiteral("EmailVerified"), emailVerified);
    identity.insert(QStringLiteral("AvatarUrl"), user.value(QStringLiteral("picture")).toString());
    identity.insert(QStringLiteral("Provider"), QStringLiteral("auth0"));
    identity.insert(QStringLiteral("Auth0Domain"), m_config.domain);
    identity.insert(QStringLiteral("AccessVia"), accessVia);

    QString saveError;
    const bool identitySaved = m_store.saveIdentity(identity, &saveError);
    if (!identitySaved) {
        m_store.clear();
        emit sessionChanged();
    }

    m_user = identity;
    emit userChanged();
    emit sessionChanged();
    setBusy(false);
    setProgress(100, false);
    const bool resumable = refreshSaved && identitySaved;
    setNote(resumable
                ? QStringLiteral("Welcome back. Auth0 verified the current identity and access.")
                : QStringLiteral("Auth0 verified this run, but the secure session could not be "
                                 "saved. Sign in again next time."),
            resumable ? QStringLiteral("good") : QString());
    setAuthorized(true);
    emit signInFinished(true, QStringLiteral("Welcome back."));
    return true;
}

bool AuthManager::continueSaved()
{
    return recheckSavedSession(true);
}

void AuthManager::forgetSaved()
{
    m_store.clear();
    emit sessionChanged();
    setNote(QStringLiteral("Sign in with Auth0 to unlock BSI Customizer."), QString());
    setProgress(0, false);
}

void AuthManager::signOut()
{
    m_store.clear();
    emit sessionChanged();
    m_user.clear();
    emit userChanged();
    setAuthorized(false);
    setBusy(false);
    setProgress(0, false);
    setNote(QStringLiteral("Signed out. Sign in with Auth0 to continue."), QString());
}
