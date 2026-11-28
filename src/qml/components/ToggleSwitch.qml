import BSICustomizer
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: control

    property string label: ""
    property string description: ""
    property bool checked: false

    // Parent decides what happens (keeps `checked` bindings intact).
    signal toggled()

    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: control.label
    Accessible.checkable: true
    Accessible.checked: control.checked
    Keys.onSpacePressed: control.toggled()
    Keys.onReturnPressed: control.toggled()

    spacing: 12

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Text {
            text: control.label
            color: Theme.text
            font.pixelSize: 14
            font.weight: Font.Medium
        }
        Text {
            visible: control.description.length > 0
            Layout.fillWidth: true
            text: control.description
            color: Theme.textDim
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }
    }

    Rectangle {
        id: track
        Layout.preferredWidth: 48
        Layout.preferredHeight: 26
        radius: 13
        gradient: Gradient {
            GradientStop { position: 0.0; color: control.checked ? Qt.darker(Theme.accent, 1.15) : Theme.troughTop }
            GradientStop { position: 1.0; color: control.checked ? Theme.accent : Theme.troughBottom }
        }
        border.width: 1
        border.color: control.activeFocus ? Theme.accent : (toggleMouse.containsMouse ? Theme.hoverBorder : control.checked ? Qt.alpha(Theme.accent, 0.7) : Theme.borderStrong)
        Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }

        // Recessed inner shadow along top of track well.
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 6; anchors.rightMargin: 6; anchors.topMargin: 1
            height: 1
            color: control.checked ? Qt.rgba(0, 0, 0, 0.28) : Theme.glassEdgeBottom
        }

        // Physical thumb drop shadow.
        Rectangle {
            width: 20; height: 20; radius: 10
            y: 4
            x: knob.x - 1
            color: Theme.dropShadow
        }

        Rectangle {
            id: knob
            width: 19
            height: 19
            radius: 9.5
            y: 3.5
            x: control.checked ? track.width - width - 3.5 : 3.5
            gradient: Gradient {
                GradientStop { position: 0.0; color: control.checked ? "#FFFFFF" : (Theme.dark ? "#D6D6E0" : "#FFFFFF") }
                GradientStop { position: 1.0; color: control.checked ? "#DCDCE8" : (Theme.dark ? "#8E8E9E" : "#D4D6E2") }
            }
            border.width: 1
            border.color: control.checked ? Qt.rgba(1, 1, 1, 0.6) : Theme.borderStrong
            Behavior on x { NumberAnimation { duration: Theme.motionDuration; easing.type: Easing.OutCubic } }

            // Knob specular rim for raised tactile feel.
            Rectangle {
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.leftMargin: 3; anchors.rightMargin: 3; anchors.topMargin: 1
                height: 1; radius: 9.5
                color: Qt.rgba(1, 1, 1, 0.85)
            }
        }

        MouseArea {
            id: toggleMouse
            hoverEnabled: true
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: control.forceActiveFocus(Qt.MouseFocusReason)
            onClicked: control.toggled()
        }
    }
}
