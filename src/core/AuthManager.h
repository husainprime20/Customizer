#pragma once

#include <QByteArray>
#include <QNetworkAccessManager>
#include <QObject>
#include <QStringList>
#include <QTcpServer>
#include <QVariantMap>

#include "SessionStore.h"

/**
 * AuthManager owns the native Auth0 sign-in gate. The login card is only UI:
 * Backend also refuses protected operations until this class has verified the
 * current Auth0 identity against the configured subject/email allowlist.
 *
 * The desktop app is a public OAuth client. It uses Authorization Code + PKCE,
 * a loopback redirect, Auth0's /userinfo endpoint, and never embeds a client
 * secret. A saved identity is only a display hint: the refresh token is
 * protected with Windows DPAPI and Auth0 is contacted again before the gate is
 * opened on a later launch.
 *
 * Configuration lives in auth.json (or the ZLP_AUTH_JSON build/runtime blob):
 * an `auth0` object with `domain`, `clientId`, and `allowedSubjects` and/or
 * `allowedEmails`. See docs/AUTH.md and auth.example.json.
 */
class AuthManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool authorized READ isAuthorized NOTIFY authorizedChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString note READ note NOTIFY noteChanged)
    Q_PROPERTY(QString noteKind READ noteKind NOTIFY noteChanged)
    Q_PROPERTY(qreal progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(bool progressIndeterminate READ progressIndeterminate NOTIFY progressChanged)
    Q_PROPERTY(QVariantMap user READ user NOTIFY userChanged)
    Q_PROPERTY(bool configured READ configured NOTIFY configChanged)
    Q_PROPERTY(QString setupHint READ setupHint NOTIFY configChanged)
    Q_PROPERTY(QString sourceFile READ sourceFile NOTIFY configChanged)
    Q_PROPERTY(bool hasSavedSession READ hasSavedSession NOTIFY sessionChanged)
    Q_PROPERTY(QVariantMap savedUser READ savedUser NOTIFY sessionChanged)
    Q_PROPERTY(QString savedMeta READ savedMeta NOTIFY sessionChanged)
    Q_PROPERTY(QString redirectUri READ redirectUri NOTIFY configChanged)

public:
    struct Config {
        bool configured = false;
        QString domain;
        QString clientId;
        QString scope = QStringLiteral("openid profile email offline_access");
        QString connection;
        QString redirectUri;
        int redirectPort = 43713;
        QStringList allowedSubjects;
        QStringList allowedEmails;
        QString sourceFile;
        QString setupHint;
    };

    struct Auth0Profile {
        bool ok = false;
        QVariantMap identity;
        QString refreshToken;
        QString message;
    };

    explicit AuthManager(QObject *parent = nullptr);
    /** Test/embedding overload with an isolated session directory. */
    AuthManager(const QString &sessionDataDir, QObject *parent = nullptr);

    /** Load auth.json + environment overrides. */
    static Config loadConfig();

    /** Return the build-time auth.json resource, or empty when not embedded. */
    static QByteArray embeddedAuthJson();

    bool isAuthorized() const { return m_authorized; }
    bool busy() const { return m_busy; }
    QString note() const { return m_note; }
    QString noteKind() const { return m_noteKind; }
    qreal progress() const { return m_progress; }
    bool progressIndeterminate() const { return m_progressIndeterminate; }
    QVariantMap user() const { return m_user; }
    bool configured() const { return m_config.configured; }
    QString setupHint() const { return m_config.setupHint; }
    QString sourceFile() const { return m_config.sourceFile; }
    QString redirectUri() const { return m_config.redirectUri; }

    bool hasSavedSession() const;
    QVariantMap savedUser() const;
    QString savedMeta() const;

    // ---- gate actions (the ONLY things the locked UI may do) ----
    /** Start an Auth0 PKCE flow. Returns {ok, Url, Listener, Redirect, Port, Manual, message}. */
    Q_INVOKABLE QVariantMap startAuth0();
    /** Paste the full Auth0 callback URL (including its state) when loopback is unavailable. */
    Q_INVOKABLE QVariantMap completeManual(const QString &urlOrCode);
    Q_INVOKABLE void cancelAuth0();
    /** Refresh the saved Auth0 credential and re-check the current allowlist. */
    Q_INVOKABLE bool continueSaved();
    /** "Use a different account": drop the saved session, stay on the card. */
    Q_INVOKABLE void forgetSaved();
    Q_INVOKABLE void signOut();

    // OAuth primitives exposed so the offline self-test can pin their behavior.
    static QString pkceVerifier();
    static QString pkceChallenge(const QString &verifier);
    static QString randomHex(int bytes);
    QString authorizeUrl(const QString &state, const QString &challenge) const;
    static void readCode(const QString &input, QString &code, QString &state);
    static bool allowedByPolicy(const Config &config, const QString &subject,
                                const QString &email, bool emailVerified,
                                QString *accessVia = nullptr);
    static QString mapAuth0TokenError(int status, const QByteArray &body,
                                      const QString &redirectUri, const QString &scope);

signals:
    void authorizedChanged();
    void busyChanged();
    void noteChanged();
    void progressChanged();
    void userChanged();
    void configChanged();
    void sessionChanged();
    void signInFinished(bool ok, const QString &message);

private:
    struct Handoff {
        bool active = false;
        QString state;
        QString verifier;
        qint64 deadlineMs = 0;
    };

    struct HttpAnswer {
        int status = 0;
        QByteArray body;
        QString error;
    };

    bool startLoopback(QString *error);
    void stopLoopback();
    QString handleCallback(const QString &path, const QString &query);

    HttpAnswer httpGet(const QString &url, const QString &bearer = QString());
    HttpAnswer httpPostForm(const QString &url, const QByteArray &form);

    Auth0Profile completeAuth0(const QString &urlOrCode);
    void finishHandoff(const Auth0Profile &profile);
    bool recheckSavedSession(bool interactiveIfCredentialMissing);
    void setNote(const QString &text, const QString &kind);
    void setProgress(qreal value, bool indeterminate);
    void setBusy(bool busy);
    void setAuthorized(bool on);

    QString callbackPage(bool success, const QString &title, const QString &detail) const;
    bool sessionMatchesConfiguredIssuer(const QVariantMap &identity) const;

    Config m_config;
    SessionStore m_store;
    QNetworkAccessManager m_nam;
    QTcpServer *m_loopback = nullptr;
    Handoff m_handoff;

    bool m_authorized = false;
    bool m_busy = false;
    QString m_note;
    QString m_noteKind;
    qreal m_progress = 0.0;
    bool m_progressIndeterminate = false;
    QVariantMap m_user;
};
