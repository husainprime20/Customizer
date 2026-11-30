import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import BSICustomizer

AbstractButton {
    id: control

    property bool primary: false
    property string iconSource: ""
    property color accentStart: Theme.accent
    property color accentEnd: Theme.accentAlt
    property real cornerRadius: height / 2

    implicitHeight: 40
    implicitWidth: Math.max(132, contentItem.implicitWidth + 34)
    hoverEnabled: true
    activeFocusOnTab: true
    scale: pressed ? 0.985 : hovered ? 1.012 : 1.0
    Behavior on scale {
        NumberAnimation { duration: Theme.motionDuration; easing.type: Easing.OutCubic }
    }

    Accessible.role: Accessible.Button
    Accessible.name: control.text

    background: Rectangle {
        radius: control.cornerRadius
        border.width: 1
        border.color: control.primary
                      ? Qt.lighter(control.accentStart, control.hovered ? 1.32 : 1.20)
                      : (control.activeFocus ? control.accentStart
                                             : control.hovered ? Theme.hoverBorder : Theme.borderStrong)
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: control.primary
                       ? (control.pressed ? control.accentEnd : control.accentStart)
                       : (control.pressed ? Theme.troughTop
                                          : control.hovered ? Theme.glassRaised : Theme.glassSurface)
            }
            GradientStop {
                position: 1.0
                color: control.primary
                       ? (control.pressed ? Theme.accentDeep : control.accentEnd)
                       : (control.pressed ? Theme.troughBottom : Theme.cardLow)
            }
        }
        Behavior on border.color {
            ColorAnimation { duration: Theme.motionDuration }
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: control.cornerRadius * 0.55
            anchors.rightMargin: control.cornerRadius * 0.55
            anchors.topMargin: 1
            height: 1
            color: Qt.rgba(1, 1, 1, control.pressed ? 0.10 : 0.40)
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Qt.rgba(1, 1, 1, control.hovered && !control.primary ? 0.035 : 0)
            Behavior on color { ColorAnimation { duration: Theme.motionDuration } }
        }
    }

    contentItem: RowLayout {
        spacing: 8
        Image {
            visible: control.iconSource.length > 0
            source: control.iconSource
            sourceSize: Qt.size(16, 16)
            Layout.preferredWidth: visible ? 16 : 0
            Layout.preferredHeight: 16
            fillMode: Image.PreserveAspectFit
            opacity: control.enabled ? 0.95 : 0.55
        }
        Text {
            Layout.fillWidth: true
            text: control.text
            color: control.primary ? Theme.primaryText : Theme.text
            font.family: Theme.bodyFont
            font.pixelSize: 11
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    opacity: enabled ? 1.0 : 0.45
    Behavior on opacity { NumberAnimation { duration: Theme.motionDuration } }
}
