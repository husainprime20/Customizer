pragma Singleton
import QtQuick

// Deep-space Liquid Glass: a near-black workspace with clear cyan-to-blue accents
// and frosted surfaces. A restrained cool-light option remains available in Settings.
QtObject {
    id: theme
    readonly property string bodyFont: "Inter"
    readonly property string headingFont: "Inter"
    readonly property string monoFont: "JetBrains Mono"
    readonly property bool reduceMotion: themes.reduceMotion
    readonly property bool backgroundMotion: themes.backgroundMotion
    readonly property int revealDuration: reduceMotion ? 0 : 220
    readonly property bool dark: themes.effectiveTheme === 0
    readonly property color defaultAccent: "#00F2FE"
    readonly property color accent: themes.accentColor
    readonly property color accentBright: Qt.lighter(accent, 1.16)
    readonly property color accentDeep: Qt.darker(accent, 1.12)
    readonly property color accentAlt: "#4FACFE"
    readonly property color highlight: "#B1F2FF"
    readonly property color accentSoft: Qt.alpha(accent, dark ? 0.16 : 0.13)
    readonly property color accentText: dark ? "#86F3FF" : "#075C70"
    readonly property color hoverFill: Qt.alpha(accent, dark ? 0.16 : 0.13)
    readonly property color hoverBorder: Qt.alpha(accent, 0.58)
    readonly property int motionDuration: reduceMotion ? 0 : 150
    // Cool light surfaces are available as an option; deep-space remains the default.
    readonly property color window: dark ? "#05050A" : "#E7ECF5"
    readonly property color sidebar: glassRail
    readonly property color topbar: window
    // Shared semantic fills intentionally use the same translucent material
    // tokens as Card, so dense editors and legacy rows inherit the glass finish.
    readonly property color card: glassSurface
    readonly property color cardLow: dark ? Qt.rgba(9 / 255, 10 / 255, 18 / 255, 0.78)
                                           : Qt.rgba(0.86, 0.89, 0.94, 0.58)
    readonly property color raised: glassRaised
    readonly property color border: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0.18, 0.24, 0.34, 0.16)
    readonly property color borderStrong: dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0.18, 0.24, 0.34, 0.26)
    readonly property color hairline: border
    readonly property color text: dark ? "#FFFFFF" : "#172031"
    readonly property color textDim: dark ? "#A0A0B0" : "#586276"
    readonly property color tertiary: dark ? "#777C90" : "#737D91"
    readonly property color soft: dark ? "#D9E4F6" : "#465166"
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

    // Liquid-glass material: translucent five-percent white fill, a lifted inner layer,
    // cyan-blue reflections and crisp top/bottom specular rims.
    readonly property color glassSurface: dark ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(1, 1, 1, 0.44)
    readonly property color glassRaised: dark ? Qt.rgba(1, 1, 1, 0.075) : Qt.rgba(1, 1, 1, 0.62)
    readonly property color glassRail: dark ? Qt.rgba(7 / 255, 8 / 255, 16 / 255, 0.78) : Qt.rgba(0.91, 0.93, 0.97, 0.82)
    readonly property color glassEdgeTop: dark ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(1, 1, 1, 0.82)
    readonly property color glassEdgeBottom: dark ? Qt.rgba(0, 0, 0, 0.42) : Qt.rgba(0.12, 0.17, 0.25, 0.14)
    readonly property color glassSheen: dark ? Qt.rgba(0.42, 0.90, 1.0, 0.055) : Qt.rgba(0.76, 0.90, 1.0, 0.26)
    readonly property color glassHighlight: dark ? Qt.rgba(0.60, 0.92, 1.0, 0.095) : Qt.rgba(1, 1, 1, 0.50)
    readonly property color troughTop: dark ? "#080912" : "#D8E0EC"
    readonly property color troughBottom: dark ? "#101321" : "#E5EAF2"
    readonly property color bevelTop: dark ? "#171B29" : "#F4F6FA"
    readonly property color bevelBottom: dark ? "#0E111B" : "#D5DEEA"
    readonly property color dropShadow: dark ? Qt.rgba(0.01, 0.01, 0.025, 0.72) : Qt.rgba(0.12, 0.16, 0.23, 0.20)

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
        return "#00F2FE";
    }
}
