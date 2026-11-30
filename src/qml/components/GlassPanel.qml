import QtQuick
import QtQuick.Effects
import BSICustomizer

Item {
    id: panel

    // Supply the ambient scene below the shell (never the whole window) for a
    // real, live frosted-glass capture without recursively sampling controls.
    property Item backdropSource: null
    property real cornerRadius: 20
    property real padding: 20
    property real blurAmount: 0.34
    readonly property bool blurSupported: GraphicsInfo.api !== GraphicsInfo.Software
    property color materialColor: Theme.glassSurface
    property color edgeColor: Theme.borderStrong
    default property alias content: contentHost.data

    implicitWidth: 320
    implicitHeight: 200
    clip: false

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 2
        anchors.topMargin: 5
        radius: panel.cornerRadius
        color: Qt.rgba(0, 0, 0, Theme.dark ? 0.30 : 0.10)
        z: -2
    }

    ShaderEffectSource {
        id: backdropCapture
        anchors.fill: parent
        sourceItem: panel.backdropSource
        sourceRect: {
            if (!panel.backdropSource)
                return Qt.rect(0, 0, 0, 0);
            const origin = panel.mapToItem(panel.backdropSource, 0, 0);
            return Qt.rect(origin.x, origin.y, panel.width, panel.height);
        }
        textureSize: Qt.size(Math.max(1, Math.ceil(panel.width)),
                             Math.max(1, Math.ceil(panel.height)))
        live: panel.visible && panel.backdropSource !== null && panel.blurSupported
        hideSource: false
        visible: panel.backdropSource !== null && panel.blurSupported
    }

    MultiEffect {
        anchors.fill: parent
        source: backdropCapture
        blurEnabled: panel.backdropSource !== null && panel.blurSupported
        blur: panel.blurAmount
        blurMax: 32
        autoPaddingEnabled: false
        visible: panel.backdropSource !== null && panel.blurSupported
    }

    Rectangle {
        anchors.fill: parent
        radius: panel.cornerRadius
        color: panel.materialColor
        border.width: 1
        border.color: panel.edgeColor
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.tint(panel.materialColor, Qt.rgba(1, 1, 1, 0.045)) }
            GradientStop { position: 1.0; color: panel.materialColor }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: panel.cornerRadius * 0.58
        anchors.rightMargin: panel.cornerRadius * 0.58
        anchors.topMargin: 1
        height: 1
        color: Theme.glassEdgeTop
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: panel.cornerRadius * 0.58
        anchors.rightMargin: panel.cornerRadius * 0.58
        anchors.bottomMargin: 1
        height: 1
        color: Theme.glassEdgeBottom
    }

    Item {
        id: contentHost
        x: panel.padding
        y: panel.padding
        width: Math.max(0, panel.width - panel.padding * 2)
        height: Math.max(0, panel.height - panel.padding * 2)
        clip: true
    }
}
