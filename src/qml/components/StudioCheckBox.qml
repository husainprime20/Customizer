import QtQuick
import QtQuick.Controls.Basic as Basic
import BSICustomizer

Basic.CheckBox {
    id: control
    implicitHeight: Math.max(32, contentItem.implicitHeight + 8)
    spacing: 9; padding: 4
    opacity: enabled ? 1 : 0.45
    indicator: Rectangle {
        x: control.leftPadding; y: (control.height - height) / 2
        implicitWidth: 18; implicitHeight: 18; radius: 5
        gradient: Gradient {
            GradientStop { position: 0.0; color: control.checked ? Qt.alpha(Theme.accent, 0.24) : Theme.troughTop }
            GradientStop { position: 1.0; color: control.checked ? Theme.accentSoft : Theme.troughBottom }
        }
        border.color: control.activeFocus || control.checked ? Theme.accent : control.hovered ? Theme.hoverBorder : Theme.borderStrong
        Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 2; height: 1
            color: control.checked ? Theme.glassEdgeTop : Theme.glassEdgeBottom
        }
        Text {
            anchors.centerIn: parent
            text: control.checkState === Qt.PartiallyChecked ? "−" : "✓"
            visible: control.checkState !== Qt.Unchecked
            color: Theme.accentText; font.pixelSize: 13
        }
    }
    contentItem: Text {
        text: control.text; textFormat: Text.PlainText
        leftPadding: control.indicator.width + control.spacing
        verticalAlignment: Text.AlignVCenter
        font.family: Theme.bodyFont; font.pixelSize: 12
        color: Theme.text; wrapMode: Text.Wrap
    }
}
