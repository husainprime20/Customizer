import QtQuick
import QtQuick.Controls.Basic
import BSICustomizer
import "../Icons.js" as Icons

AbstractButton {
    id: item

    property string label: ""
    property string iconPath: ""
    property bool active: false
    property bool compact: false
    property bool sectionItem: false
    property bool disclosure: false
    property bool disclosureExpanded: false

    implicitHeight: compact ? 33 : 40
    hoverEnabled: true
    activeFocusOnTab: true
    Behavior on height { NumberAnimation { duration: Theme.motionDuration; easing.type: Easing.OutCubic } }
    Accessible.role: Accessible.Button
    Accessible.name: label

    background: Rectangle {
        radius: item.compact ? 9 : 11
        color: item.active
               ? Qt.alpha(Theme.accent, 0.12)
               : item.hovered ? Qt.alpha(Theme.text, 0.045) : "transparent"
        border.width: item.active || item.hovered ? 1 : 0
        border.color: item.active ? Qt.alpha(Theme.accent, 0.26) : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.motionDuration } }
        Behavior on border.color { ColorAnimation { duration: Theme.motionDuration } }
        Rectangle {
            visible: item.active
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 3
            radius: 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.accent }
                GradientStop { position: 1.0; color: Theme.accentAlt }
            }
        }
    }

    contentItem: Text {
        text: item.label
        leftPadding: item.compact ? 52 : 54
        rightPadding: item.disclosure ? 24 : 8
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        color: item.active ? Theme.text : (item.hovered ? Theme.text : Theme.textDim)
        font.family: Theme.bodyFont
        font.pixelSize: item.sectionItem ? 10 : 11
        font.weight: item.active ? Font.DemiBold : Font.Medium
        font.letterSpacing: item.sectionItem ? 0.9 : 0
    }

    Image {
        visible: item.iconPath.length > 0
        x: item.compact ? 20 : 20
        anchors.verticalCenter: parent.verticalCenter
        width: item.compact ? 17 : 19
        height: item.compact ? 17 : 19
        source: Icons.icon(item.iconPath, item.active ? Theme.accentText : Theme.tertiary)
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectFit
    }

    Text {
        visible: item.disclosure
        anchors.right: parent.right
        anchors.rightMargin: 13
        anchors.verticalCenter: parent.verticalCenter
        text: item.disclosureExpanded ? "⌄" : "›"
        color: item.active ? Theme.accentText : Theme.tertiary
        font.pixelSize: 14
        Behavior on rotation { NumberAnimation { duration: Theme.motionDuration } }
    }

    opacity: enabled ? 1.0 : 0.48
    Behavior on opacity { NumberAnimation { duration: Theme.motionDuration } }
}
