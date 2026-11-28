import QtQuick
import QtQuick.Controls.Basic as Basic
import BSICustomizer

Basic.TabBar {
    implicitHeight: 42
    padding: 4; spacing: 4
    background: Rectangle {
        radius: 12
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.troughTop }
            GradientStop { position: 1.0; color: Theme.troughBottom }
        }
        border.color: Theme.borderStrong
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 6; anchors.rightMargin: 6; anchors.topMargin: 1
            height: 1; color: Theme.glassEdgeBottom
        }
    }
}
