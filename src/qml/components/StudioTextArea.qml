import QtQuick
import QtQuick.Controls.Basic as Basic
import BSICustomizer

Basic.TextArea {
    id: control
    implicitHeight: 100
    padding: 12
    color: Theme.text; placeholderTextColor: Theme.textDim
    selectionColor: Theme.accent; selectedTextColor: Theme.primaryText
    font.family: Theme.monoFont; font.pixelSize: 11
    selectByMouse: true; wrapMode: TextEdit.Wrap
    background: Rectangle {
        radius: 10
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.troughTop }
            GradientStop { position: 1.0; color: Theme.troughBottom }
        }
        border.color: control.activeFocus ? Theme.accent : control.hovered ? Theme.hoverBorder : Theme.borderStrong
        Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 6; anchors.rightMargin: 6; anchors.topMargin: 1
            height: 1; color: Theme.glassEdgeBottom
        }
    }
}
