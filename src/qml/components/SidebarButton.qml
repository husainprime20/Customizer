import BSICustomizer
import QtQuick
import "../Icons.js" as Icons

Item {
    id: button

    property string label
    property string iconPath    // Nucleo resource token or inline SVG from Icons.js
    property bool active: false

    signal clicked()

    height: 38
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: button.label
    Keys.onReturnPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    // Outer shell — transparent so gradient children paint cleanly
    Item {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4

        // Ambient drop shadow when active
        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            radius: 8
            color: "transparent"
            border.width: button.active ? 1 : 0
            border.color: button.active ? Qt.rgba(0, 0, 0, 0.35) : "transparent"
            Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }
        }

        // Body: bevel gradient on active, glass-hover on containsMouse, transparent otherwise
        Rectangle {
            id: bodyRect
            anchors.fill: parent
            radius: 7
            color: "transparent"
            border.width: button.activeFocus || button.active || hoverArea.containsMouse ? 1 : 0
            border.color: button.activeFocus ? Theme.accent
                          : button.active ? Theme.borderStrong : Theme.hoverBorder

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: button.active ? Theme.glassRaised
                           : hoverArea.containsMouse ? Qt.tint(Theme.glassRaised, Theme.hoverFill) : "transparent"
                }
                GradientStop {
                    position: 1
                    color: button.active ? Theme.glassSurface
                           : hoverArea.containsMouse ? Qt.tint(Theme.glassSurface, Theme.hoverFill) : "transparent"
                }
            }

            // Top specular rim — visible on selected and hovered glass.
            Rectangle {
                visible: button.active || hoverArea.containsMouse
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                radius: 7
                color: Theme.glassEdgeTop
            }

            // Left accent bar — active indicator replacing the dot
            Rectangle {
                visible: button.active
                anchors.left: parent.left
                anchors.leftMargin: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 20
                radius: 2
                color: Theme.accent
            }

            // Right LED pip — accent dot
            Rectangle {
                visible: button.active
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 5; height: 5; radius: 3
                color: Theme.accent
                // tiny specular top-left
                Rectangle {
                    anchors.top: parent.top; anchors.left: parent.left
                    anchors.topMargin: 1; anchors.leftMargin: 1
                    width: 2; height: 2; radius: 1
                    color: Qt.rgba(1,1,1,0.5)
                }
            }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 17
            spacing: 11

            Image {
                source: Icons.icon(button.iconPath,
                                   button.active ? Theme.accentText : Theme.textDim)
                width: 17
                height: 17
                smooth: true
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: button.label
                color: button.active ? Theme.accentText : Theme.textDim
                font.pixelSize: 12
                font.weight: button.active ? Font.DemiBold : Font.Normal
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: button.forceActiveFocus(Qt.MouseFocusReason)
        onClicked: button.clicked()
    }
}
