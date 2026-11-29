pragma Singleton
import QtQuick

// Aegean Slate: a professional blue-green control center that stays legible in
// dark mode and keeps light mode warm, grounded, and comfortably below pure white.
QtObject {
    id: theme
    readonly property string bodyFont: "Inter"
    readonly property string headingFont: "Inter"
    readonly property string monoFont: "JetBrains Mono"
    readonly property bool reduceMotion: themes.reduceMotion
    readonly property bool backgroundMotion: themes.backgroundMotion
    readonly property int revealDuration: reduceMotion ? 0 : 220
    readonly property bool dark: themes.effectiveTheme === 0
    readonly property color defaultAccent: "#4FA393"
    readonly property color accent: themes.accentColor
    readonly property color accentBright: Qt.lighter(accent, 1.16)
    readonly property color accentDeep: Qt.darker(accent, 1.12)
    readonly property color accentAlt: "#457E93"
    readonly property color highlight: "#B6DED7"
    readonly property color accentSoft: Qt.alpha(accent, dark ? 0.16 : 0.13)
    readonly property color accentText: dark ? "#B9E4DC" : "#285F56"
    readonly property color hoverFill: Qt.alpha(accent, dark ? 0.16 : 0.13)
    readonly property color hoverBorder: Qt.alpha(accent, 0.58)
    readonly property int motionDuration: reduceMotion ? 0 : 150
    // Warm mineral light surfaces are intentionally softer than paper white.
    readonly property color window: dark ? "#111820" : "#E0DAD0"
    readonly property color sidebar: glassRail
    readonly property color topbar: window
    // Shared semantic fills intentionally use the same translucent material
    // tokens as Card, so dense editors and legacy rows inherit the glass finish.
    readonly property color card: glassSurface
    readonly property color cardLow: dark ? Qt.rgba(12 / 255, 18 / 255, 23 / 255, 0.78)
                                           : Qt.rgba(0.75, 0.72, 0.67, 0.44)
    readonly property color raised: glassRaised
    readonly property color border: dark ? Qt.rgba(0.55, 0.78, 0.76, 0.18) : Qt.rgba(0.22, 0.27, 0.25, 0.20)
    readonly property color borderStrong: dark ? Qt.rgba(0.62, 0.84, 0.82, 0.34) : Qt.rgba(0.22, 0.27, 0.25, 0.30)
    readonly property color hairline: border
    readonly property color text: dark ? "#F2F6F5" : "#303937"
    readonly property color textDim: dark ? "#B7C4C1" : "#5B6661"
    readonly property color tertiary: dark ? "#81938F" : "#747A71"
    readonly property color soft: dark ? "#D0DDDA" : "#525C56"
    readonly property color danger: dark ? "#F58C91" : "#A43138"
    readonly property color ok: dark ? "#A9D8B6" : "#42694A"
    readonly property color ready: "#72C79B"
    readonly property color warn: dark ? "#EDC57B" : "#925D1E"

    // Compare WCAG contrast against a deep slate and white instead of
    // guessing from encoded RGB brightness. This picks the stronger label color for any custom accent.
    function linearChannel(value) {
        return value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4);
    }
    function relativeLuminance(value) {
        return 0.2126 * linearChannel(value.r)
             + 0.7152 * linearChannel(value.g)
             + 0.0722 * linearChannel(value.b);
    }
    function contrastRatio(first, second) {
        const firstLuminance = relativeLuminance(first);
        const secondLuminance = relativeLuminance(second);
        return (Math.max(firstLuminance, secondLuminance) + 0.05)
             / (Math.min(firstLuminance, secondLuminance) + 0.05);
    }
    readonly property color primaryTextDark: "#11231F"
    readonly property color primaryTextLight: "#FFFFFF"
    function primaryTextFor(value) {
        return contrastRatio(primaryTextDark, value) >= contrastRatio(primaryTextLight, value)
             ? primaryTextDark : primaryTextLight;
    }
    readonly property color primaryText: primaryTextFor(accent)
    readonly property color primaryTextPressed: primaryTextFor(accentDeep)

    // Liquid-glass material: translucent slate fill, a lifted inner layer,
    // cool sea-glass sheen and crisp top/bottom specular rims.
    readonly property color glassSurface: dark ? Qt.rgba(22 / 255, 32 / 255, 40 / 255, 0.72) : Qt.rgba(0.75, 0.72, 0.67, 0.48)
    readonly property color glassRaised: dark ? Qt.rgba(38 / 255, 52 / 255, 62 / 255, 0.76) : Qt.rgba(0.94, 0.91, 0.87, 0.62)
    readonly property color glassRail: dark ? Qt.rgba(16 / 255, 23 / 255, 29 / 255, 0.78) : Qt.rgba(0.74, 0.72, 0.68, 0.76)
    readonly property color glassEdgeTop: dark ? Qt.rgba(0.72, 0.87, 0.85, 0.25) : Qt.rgba(1, 1, 1, 0.72)
    readonly property color glassEdgeBottom: dark ? Qt.rgba(0, 0, 0, 0.42) : Qt.rgba(0.20, 0.19, 0.17, 0.18)
    readonly property color glassSheen: dark ? Qt.rgba(0.60, 0.82, 0.80, 0.085) : Qt.rgba(1, 0.96, 0.88, 0.28)
    readonly property color glassHighlight: dark ? Qt.rgba(0.71, 0.90, 0.86, 0.12) : Qt.rgba(1, 1, 1, 0.46)
    readonly property color troughTop: dark ? "#0C1217" : "#C7C0B5"
    readonly property color troughBottom: dark ? "#18232C" : "#DBD4CA"
    readonly property color bevelTop: dark ? "#293741" : "#EEE8DE"
    readonly property color bevelBottom: dark ? "#18232C" : "#D1CAC0"
    readonly property color dropShadow: dark ? Qt.rgba(0.02, 0.05, 0.07, 0.56) : Qt.rgba(0.17, 0.15, 0.12, 0.22)

    // Compatibility aliases used by existing editors and the sign-in gate.
    readonly property color neon: accent
    readonly property color neonSoft: Qt.alpha(accent, 0.35)
    readonly property color neonFaint: Qt.alpha(accent, 0.12)
    readonly property color green: ok
    readonly property color purple: dark ? "#D1B5FF" : "#64428F"
    readonly property color blue: dark ? "#A7C7FF" : "#315F9D"
    readonly property color logGreen: ok
    readonly property color logRed: danger
    readonly property color logOrange: warn
    readonly property color logBlue: blue
    readonly property color logGray: textDim

    function logColor(name) {
        if (name === "green") return logGreen;
        if (name === "red") return logRed;
        if (name === "orange") return logOrange;
        if (name === "blue") return logBlue;
        return logGray;
    }

    // "#RRGGBB", upper-case. Qt prints a color as "#AARRGGBB" whenever alpha < 255;
    // BlueStacks' own records use plain 6-digit hex, so the alpha pair is dropped.
    function hexFromColor(c) {
        const s = String(c);
        if (/^#[0-9a-fA-F]{8}$/.test(s))
            return ("#" + s.substring(3)).toUpperCase();
        if (/^#[0-9a-fA-F]{6}$/.test(s))
            return s.toUpperCase();
        return "#4FA393";
    }
}
