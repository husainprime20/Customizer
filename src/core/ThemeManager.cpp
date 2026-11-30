#include "ThemeManager.h"

#include <QGuiApplication>
#include <QSettings>
#include <QStyleHints>

ThemeManager::ThemeManager(QObject *parent)
    : QObject(parent)
{
    const QSettings s;
    m_reduceMotion = s.value(QStringLiteral("appearance/reduceMotion"), false).toBool();
    m_backgroundMotion = s.value(QStringLiteral("appearance/backgroundMotion"), true).toBool();
    m_theme = s.value(QStringLiteral("appearance/theme"), int(Dark)).toInt();
    if (m_theme < Dark || m_theme > System)
        m_theme = Dark;

    constexpr auto defaultAccent = "#00f2fe";
    m_accent = QColor(s.value(QStringLiteral("appearance/accent"),
                              QString::fromLatin1(defaultAccent)).toString());
    // Migrate known stock palette defaults to Liquid Glass while preserving
    // custom values selected by the user in Appearance settings.
    if (!m_accent.isValid()
        || m_accent == QColor(QStringLiteral("#9ce9c1"))
        || m_accent == QColor(QStringLiteral("#7c5cff"))
        || m_accent == QColor(QStringLiteral("#ff6b35"))
        || m_accent == QColor(QStringLiteral("#4fa393"))
        || m_accent == QColor(QStringLiteral("#457e93")))
        m_accent = QColor(QString::fromLatin1(defaultAccent));

#if QT_VERSION >= QT_VERSION_CHECK(6, 5, 0)
    // In "System" mode, follow live OS dark/light switches.
    connect(QGuiApplication::styleHints(), &QStyleHints::colorSchemeChanged,
            this, &ThemeManager::effectiveThemeChanged);
#endif
}

void ThemeManager::setTheme(int theme)
{
    if (theme < Dark || theme > System || theme == m_theme)
        return;

    m_theme = theme;
    QSettings().setValue(QStringLiteral("appearance/theme"), m_theme);

    // NOTIFY is what wakes up every QML binding that reads themes.theme.
    emit themeChanged(m_theme);
    emit effectiveThemeChanged();
}

int ThemeManager::effectiveTheme() const
{
    if (m_theme != System)
        return m_theme;

#if QT_VERSION >= QT_VERSION_CHECK(6, 5, 0)
    return QGuiApplication::styleHints()->colorScheme() == Qt::ColorScheme::Dark
               ? int(Dark)
               : int(Light);
#else
    return int(Dark);
#endif
}

void ThemeManager::setAccentColor(const QColor &color)
{
    if (!color.isValid() || color == m_accent)
        return;

    m_accent = color;
    QSettings().setValue(QStringLiteral("appearance/accent"), m_accent.name());
    emit accentColorChanged(m_accent);
}

void ThemeManager::setReduceMotion(bool enabled)
{
    if (m_reduceMotion == enabled) return;
    m_reduceMotion = enabled;
    QSettings().setValue(QStringLiteral("appearance/reduceMotion"), enabled);
    emit reduceMotionChanged();
}

void ThemeManager::setBackgroundMotion(bool enabled)
{
    if (m_backgroundMotion == enabled) return;
    m_backgroundMotion = enabled;
    QSettings().setValue(QStringLiteral("appearance/backgroundMotion"), enabled);
    emit backgroundMotionChanged();
}
