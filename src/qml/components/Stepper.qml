import BSICustomizer
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: control

    property string label: ""
    property int value: 0
    property int from: 0
    property int to: 100
    property int step: 1

    spacing: 12

    Text {
        text: control.label
        color: Theme.text
        font.pixelSize: 14
        Layout.fillWidth: true
    }

    Row {
        spacing: 6

        Rectangle {
            width: 32
            height: 32
            radius: 8
            gradient: Gradient {
                GradientStop { position: 0.0; color: minusArea.pressed ? Theme.troughTop : Theme.bevelTop }
                GradientStop { position: 1.0; color: minusArea.pressed ? Theme.troughBottom : Theme.bevelBottom }
            }
            border.width: 1
            border.color: minusArea.containsMouse ? Theme.hoverBorder : Theme.borderStrong
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 4; anchors.topMargin: 1; height: 1; color: minusArea.pressed ? Theme.glassEdgeBottom : Theme.glassEdgeTop }
            Text {
                anchors.centerIn: parent
                text: "\u2212"
                color: Theme.textDim
                font.pixelSize: 16
            }
            MouseArea {
                id: minusArea
                hoverEnabled: true
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: control.value = Math.max(control.from, control.value - control.step)
            }
        }

        Rectangle {
            width: 88
            height: 32
            radius: 8
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.troughTop }
                GradientStop { position: 1.0; color: Theme.troughBottom }
            }
            border.width: 1
            border.color: Theme.borderStrong
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 4; anchors.topMargin: 1; height: 1; color: Theme.glassEdgeBottom }
            Text {
                anchors.centerIn: parent
                text: control.value
                color: Theme.text
                font.family: Theme.monoFont
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }

        Rectangle {
            width: 32
            height: 32
            radius: 8
            gradient: Gradient {
                GradientStop { position: 0.0; color: plusArea.pressed ? Theme.troughTop : Theme.bevelTop }
                GradientStop { position: 1.0; color: plusArea.pressed ? Theme.troughBottom : Theme.bevelBottom }
            }
            border.width: 1
            border.color: plusArea.containsMouse ? Theme.hoverBorder : Theme.borderStrong
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 4; anchors.topMargin: 1; height: 1; color: plusArea.pressed ? Theme.glassEdgeBottom : Theme.glassEdgeTop }
            Text {
                anchors.centerIn: parent
                text: "+"
                color: Theme.textDim
                font.pixelSize: 16
            }
            MouseArea {
                id: plusArea
                hoverEnabled: true
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: control.value = Math.min(control.to, control.value + control.step)
            }
        }
    }
}
