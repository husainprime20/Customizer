import QtQuick
import QtQuick.Controls.Basic
import BSICustomizer
import "../Icons.js" as Icons
AbstractButton {
    id: control
    property string glyph: "<path d='m9 6 9 6-9 6z'/>"
    property bool filled: false
    implicitWidth: 32; implicitHeight: 32
    Accessible.name: text
    ToolTip.visible: hovered
    ToolTip.text: text
    background: Rectangle {
        radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: control.filled ? (control.down ? "#d8d8e4" : "#ffffff") : (control.down ? Theme.troughTop : Theme.glassRaised) }
            GradientStop { position: 1.0; color: control.filled ? (control.down ? "#bcbcc9" : "#e3e3ec") : (control.down ? Theme.troughBottom : Theme.glassSurface) }
        }
        border.color: control.activeFocus ? Theme.accent : control.filled ? Qt.rgba(1, 1, 1, 0.45) : control.hovered ? Theme.hoverBorder : Theme.borderStrong
        Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top; anchors.topMargin: 1
            width: parent.width * 0.48; height: 1
            color: control.down ? Theme.glassEdgeBottom : Theme.glassEdgeTop
        }
    }
    contentItem: Image {
        source: Icons.icon(control.glyph, control.filled ? "#101015" : Theme.textDim)
        sourceSize: Qt.size(14,14); fillMode: Image.Pad
    }
}
