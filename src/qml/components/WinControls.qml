import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import BSICustomizer
import "../Icons.js" as Icons

// Shared, keyboard-accessible chrome for the frameless sign-in and studio windows.
Row {
    id: controls

    property var appWindow
    property int barHeight: 48
    readonly property bool maximized: appWindow && appWindow.visibility === Window.Maximized

    spacing: barHeight >= 44 ? 0 : 4
    implicitWidth: childrenRect.width
    implicitHeight: barHeight

    function activate(operation) {
        if (!appWindow)
            return;
        if (operation === "minimize") {
            appWindow.showMinimized();
        } else if (operation === "maximize") {
            if (maximized)
                appWindow.showNormal();
            else
                appWindow.showMaximized();
        } else if (operation === "close") {
            appWindow.close();
        }
    }

    component WindowButton: AbstractButton {
        id: button
        property string label: ""
        property string glyph: ""
        property string operation: ""
        property bool closeButton: false

        implicitWidth: controls.barHeight >= 44 ? 46 : 34
        implicitHeight: controls.barHeight
        padding: 0
        enabled: !!controls.appWindow
        Accessible.role: Accessible.Button
        Accessible.name: label
        ToolTip.visible: hovered
        ToolTip.text: label

        background: Rectangle {
            radius: 9
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: button.closeButton && (button.hovered || button.down)
                           ? (Theme.dark ? "#a63949" : "#b93849")
                           : button.down ? Theme.troughTop
                           : button.hovered ? Theme.glassRaised : Theme.glassSurface
                }
                GradientStop {
                    position: 1.0
                    color: button.closeButton && (button.hovered || button.down)
                           ? (Theme.dark ? "#852b3a" : "#9e2f40")
                           : button.down ? Theme.troughBottom
                           : button.hovered ? Theme.bevelBottom : "transparent"
                }
            }
            border.width: button.activeFocus ? 1 : (button.hovered ? 1 : 0)
            border.color: button.closeButton && (button.hovered || button.down)
                          ? "transparent"
                          : button.activeFocus ? Theme.accent : Theme.hoverBorder
            Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }

            Rectangle {
                visible: button.hovered && !button.closeButton && !button.down
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.top: parent.top
                anchors.topMargin: 1
                height: 1
                color: Theme.glassEdgeTop
            }
        }

        contentItem: Image {
            anchors.centerIn: parent
            width: 16
            height: 16
            sourceSize: Qt.size(16, 16)
            fillMode: Image.PreserveAspectFit
            source: Icons.icon(button.glyph,
                               button.closeButton && (button.hovered || button.down)
                               ? "#ffffff"
                               : (button.activeFocus || button.hovered ? Theme.accentText : Theme.textDim))
        }

        onClicked: controls.activate(operation)
    }

    WindowButton {
        label: qsTr("Minimize")
        operation: "minimize"
        glyph: "<path d='M5 12h14'/>"
    }
    WindowButton {
        label: controls.maximized ? qsTr("Restore down") : qsTr("Maximize")
        operation: "maximize"
        glyph: controls.maximized
                ? "<rect x='8' y='8' width='11' height='11' rx='1'/><path d='M16 8V6a1 1 0 0 0-1-1H6a1 1 0 0 0-1 1v9a1 1 0 0 0 1 1h2'/>"
                : "<rect x='5' y='5' width='14' height='14' rx='1'/>"
    }
    WindowButton {
        label: qsTr("Close window")
        operation: "close"
        closeButton: true
        glyph: "<path d='m7 7 10 10M17 7 7 17'/>"
    }
}
