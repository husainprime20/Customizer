import BSICustomizer
import QtQuick

// Liquid-glass studio controls, shared by every existing editor.
Rectangle {
    id: button

    property string text
    property bool accent: false

    // Tracked with a HoverHandler, not the MouseArea: the MouseArea is disabled
    // with the button, and a disabled button still needs to explain itself
    // through a ToolTip.
    readonly property bool hovered: buttonHover.hovered

    signal clicked()

    implicitWidth: buttonLabel.implicitWidth + 30
    implicitHeight: 36
    radius: height / 2

    // Press feedback stays inside the hit target; no layout scaling or delays.
    Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }
    Behavior on color { ColorAnimation { duration: Theme.motionDuration } }
    color: button.accent ? (buttonArea.pressed ? Theme.accentDeep : Theme.accent)
                         : (buttonArea.pressed ? Theme.troughTop : (buttonArea.containsMouse ? Theme.hoverFill : Theme.bevelBottom))
    gradient: button.accent
              ? (buttonArea.pressed ? accentPressedGrad : accentGrad)
              : bevelGrad
    Gradient {
        id: accentGrad
        GradientStop { position: 0.0; color: Theme.accentBright }
        GradientStop { position: 1.0; color: Theme.accent }
    }
    Gradient {
        id: accentPressedGrad
        GradientStop { position: 0.0; color: Theme.accent }
        GradientStop { position: 1.0; color: Theme.accentDeep }
    }
    Gradient {
        id: bevelGrad
        GradientStop {
            position: 0.0
            color: buttonArea.pressed ? Theme.troughTop
                 : (buttonArea.containsMouse ? Qt.tint(Theme.glassRaised, Theme.hoverFill) : Theme.glassRaised)
        }
        GradientStop {
            position: 1.0
            color: buttonArea.pressed ? Theme.troughBottom
                 : (buttonArea.containsMouse ? Qt.tint(Theme.glassSurface, Theme.hoverFill) : Theme.glassSurface)
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.glassSheen }
            GradientStop { position: 0.58; color: Qt.alpha(Theme.glassSheen, 0) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
    border.width: 1
    border.color: button.activeFocus ? Theme.accentBright
                  : (button.accent ? Qt.lighter(Theme.accent, 1.24)
                                   : (buttonArea.containsMouse ? Theme.hoverBorder : Theme.borderStrong))
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: button.text
    Keys.onReturnPressed: (event) => {
        if (button.enabled && !event.isAutoRepeat)
            button.clicked();
        event.accepted = true;
    }
    Keys.onEnterPressed: (event) => {
        if (button.enabled && !event.isAutoRepeat)
            button.clicked();
        event.accepted = true;
    }
    Keys.onSpacePressed: (event) => {
        if (button.enabled && !event.isAutoRepeat)
            button.clicked();
        event.accepted = true;
    }
    opacity: button.enabled ? 1.0 : 0.45
    Behavior on opacity { NumberAnimation { duration: Theme.motionDuration } }

    // Top specular bevel rim (flips to recessed shadow when pressed).
    Rectangle {
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.leftMargin: parent.radius * 0.5; anchors.rightMargin: parent.radius * 0.5; anchors.topMargin: 1
        height: 1
        color: buttonArea.pressed ? Theme.glassEdgeBottom
             : (button.accent ? Qt.rgba(1, 1, 1, 0.55) : Theme.glassEdgeTop)
    }
    // Bottom bevel shadow.
    Rectangle {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.leftMargin: parent.radius * 0.5; anchors.rightMargin: parent.radius * 0.5; anchors.bottomMargin: 1
        height: 1
        color: buttonArea.pressed ? Theme.glassEdgeTop : Theme.glassEdgeBottom
    }
    Rectangle {
        anchors.fill: parent; radius: parent.radius
        color: Qt.alpha(Theme.accent, button.accent ? 0.16 : 0.10)
        opacity: buttonArea.pressed ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.motionDuration } }
    }
    Text {
        id: buttonLabel
        anchors.centerIn: parent
        text: button.text
        color: button.accent
               ? (buttonArea.pressed ? Theme.primaryTextPressed : Theme.primaryText)
               : Theme.text
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    MouseArea {
        id: buttonArea
        anchors.fill: parent
        enabled: button.enabled
        hoverEnabled: true
        cursorShape: button.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        // Finish a focused color/path edit BEFORE the action consumes it.
        onPressed: button.forceActiveFocus(Qt.MouseFocusReason)
        onClicked: button.clicked()
    }

    HoverHandler {
        id: buttonHover
    }
}
