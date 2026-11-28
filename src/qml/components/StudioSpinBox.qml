import QtQuick
import QtQuick.Controls.Basic as Basic
import BSICustomizer

Basic.SpinBox {
    id: control
    implicitWidth: 114; implicitHeight: 36
    leftPadding: 30; rightPadding: 30; topPadding: 4; bottomPadding: 4
    opacity: enabled ? 1 : 0.45
    font.family: Theme.monoFont; font.pixelSize: 12
    contentItem: TextInput {
        text: control.displayText
        font: control.font; color: Theme.text
        selectionColor: Theme.accent; selectedTextColor: Theme.primaryText
        horizontalAlignment: Qt.AlignHCenter; verticalAlignment: Qt.AlignVCenter
        readOnly: !control.editable; validator: control.validator
        inputMethodHints: Qt.ImhFormattedNumbersOnly
        selectByMouse: true; clip: true
    }
    up.indicator: Rectangle {
        x: control.width - width; width: 30; height: control.height; radius: 9
        gradient: Gradient {
            GradientStop { position: 0.0; color: control.up.pressed ? Theme.troughTop : Theme.bevelTop }
            GradientStop { position: 1.0; color: control.up.pressed ? Theme.troughBottom : Theme.bevelBottom }
        }
        border.width: 1; border.color: control.up.hovered ? Theme.hoverBorder : Theme.border
        Text { anchors.centerIn: parent; text: "+"; color: control.value < control.to || control.wrap ? Theme.text : Theme.tertiary; font.pixelSize: 17 }
    }
    down.indicator: Rectangle {
        width: 30; height: control.height; radius: 9
        gradient: Gradient {
            GradientStop { position: 0.0; color: control.down.pressed ? Theme.troughTop : Theme.bevelTop }
            GradientStop { position: 1.0; color: control.down.pressed ? Theme.troughBottom : Theme.bevelBottom }
        }
        border.width: 1; border.color: control.down.hovered ? Theme.hoverBorder : Theme.border
        Text { anchors.centerIn: parent; text: "−"; color: control.value > control.from || control.wrap ? Theme.text : Theme.tertiary; font.pixelSize: 17 }
    }
    background: Rectangle {
        radius: 10
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.troughTop }
            GradientStop { position: 1.0; color: Theme.troughBottom }
        }
        border.color: control.activeFocus ? Theme.accent : control.hovered ? Theme.hoverBorder : Theme.borderStrong
        Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }
    }
}
