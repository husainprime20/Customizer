import QtQuick
import QtQuick.Controls.Basic as Basic
import BSICustomizer

Basic.TextField {
    id: control
    implicitHeight: 36
    leftPadding: 12; rightPadding: 12; topPadding: 8; bottomPadding: 8
    color: Theme.text; placeholderTextColor: Theme.textDim
    selectionColor: Theme.accent; selectedTextColor: Theme.primaryText
    font.family: Theme.bodyFont; font.pixelSize: 12
    selectByMouse: true
    background: Rectangle {
        radius: 10
        // Recessed well outer shadow for depth.
        Rectangle {
            x: 1; y: 2
            width: parent.width - 2; height: parent.height
            radius: 10
            color: Theme.dropShadow
            z: -1
        }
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
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.leftMargin: 6; anchors.rightMargin: 6; anchors.bottomMargin: 1
            height: 1; color: Theme.glassEdgeTop; opacity: 0.45
        }
    }
}
