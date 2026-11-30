import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import BSICustomizer
import "../Icons.js" as Icons

Item {
    id: dashPage
    objectName: "studioDashboard"
    signal navigate(int index)
    signal notify(string message)
    property var instances: []
    property var backdropSource: null

    function detectInstances() {
        if (!backend.busy)
            dashPage.instances = backend.detectInstances();
    }

    component Metric: Rectangle {
        id: metric
        property string value
        property string caption
        implicitHeight: 84
        radius: 15
        color: Theme.glassSurface
        border.color: Theme.border
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 1
            height: 1; color: Theme.glassEdgeTop
        }
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 15; spacing: 6
            Text { text: metric.caption.toUpperCase(); color: Theme.textDim; font.pixelSize: 8; font.letterSpacing: 1.2 }
            Text { Layout.fillWidth: true; text: metric.value; textFormat: Text.PlainText; color: Theme.text; font.family: Theme.headingFont; font.pixelSize: 19; font.weight: Font.DemiBold; elide: Text.ElideRight }
        }
    }

    ScrollView {
        id: scroll
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            id: content
            width: scroll.availableWidth
            spacing: 14

            GlassPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 154
                backdropSource: dashPage.backdropSource
                padding: 23
                cornerRadius: 22

                RowLayout {
                    anchors.fill: parent
                    spacing: 18
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 7
                        Text { text: qsTr("CONTROL CENTER  /  OVERVIEW"); color: Theme.accentText; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.5 }
                        Text { text: qsTr("Customize your emulator."); color: Theme.text; font.family: Theme.headingFont; font.pixelSize: 27; font.weight: Font.Bold; font.letterSpacing: -0.5; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: qsTr("A focused workspace for player themes, system tweaks and safe recovery."); color: Theme.textDim; font.pixelSize: 11; wrapMode: Text.Wrap }
                    }
                    ColumnLayout {
                        spacing: 8
                        LiquidButton {
                            text: qsTr("Open Theme Studio")
                            iconSource: Icons.icon(Icons.theme, Theme.primaryText)
                            primary: true
                            enabled: !backend.busy
                            onClicked: dashPage.navigate(1)
                        }
                        ActionButton {
                            Layout.fillWidth: true
                            text: qsTr("Patch workspace")
                            enabled: !backend.busy
                            onClicked: dashPage.navigate(9)
                        }
                    }
                }
            }

            GridLayout {
                id: overviewGrid
                Layout.fillWidth: true
                columns: scroll.availableWidth >= 940 ? 2 : 1
                columnSpacing: 14
                rowSpacing: 14

                GlassPanel {
                    objectName: "installationCard"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 300
                    backdropSource: dashPage.backdropSource
                    padding: 18
                    cornerRadius: 20

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Rectangle {
                                Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 12
                                color: Theme.accentSoft; border.color: Theme.borderStrong
                                Image { anchors.centerIn: parent; width: 19; height: 19; source: Icons.icon(Icons.dashboard, Theme.accentText); sourceSize: Qt.size(19, 19) }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 3
                                Text { text: qsTr("INSTALLATION"); color: Theme.accentText; font.pixelSize: 8; font.weight: Font.Bold; font.letterSpacing: 1.45 }
                                Text { text: qsTr("Player profiles"); color: Theme.text; font.family: Theme.headingFont; font.pixelSize: 16; font.weight: Font.DemiBold }
                            }
                            Rectangle {
                                Layout.preferredWidth: profileCount.implicitWidth + 18; Layout.preferredHeight: 24; radius: 12
                                color: Theme.glassSurface; border.color: Theme.border
                                Text { id: profileCount; anchors.centerIn: parent; text: qsTr("%1 found").arg(backend.installs.length); color: Theme.textDim; font.pixelSize: 8; font.weight: Font.DemiBold }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 56
                            radius: 13
                            color: Qt.alpha(Theme.accent, 0.065)
                            border.color: Qt.alpha(Theme.accent, 0.19)
                            RowLayout {
                                anchors.fill: parent; anchors.margins: 10; spacing: 10
                                Rectangle {
                                    Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: 10
                                    color: Theme.glassSurface; border.color: Theme.border
                                    Image { anchors.centerIn: parent; width: 18; height: 18; source: Icons.icon(Icons.dashboard, Theme.accentText); sourceSize: Qt.size(18, 18) }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: qsTr("ACTIVE TARGET"); color: Theme.tertiary; font.pixelSize: 7; font.weight: Font.Bold; font.letterSpacing: 1.1 }
                                    Text { Layout.fillWidth: true; text: backend.exePath ? backend.exePath.replace(/\\/g, "/").split("/").pop() : qsTr("No player selected"); textFormat: Text.PlainText; color: Theme.text; font.pixelSize: 10; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                    Text { Layout.fillWidth: true; text: backend.exePath || qsTr("Choose an installation or set its path below."); textFormat: Text.PlainText; color: Theme.textDim; font.pixelSize: 8; elide: Text.ElideMiddle }
                                }
                                Rectangle { width: 7; height: 7; radius: 4; color: backend.exePath ? Theme.ready : Theme.tertiary; anchors.verticalCenter: parent.verticalCenter }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            LiquidButton {
                                text: qsTr("Detect installations")
                                iconSource: Icons.icon(Icons.refresh, Theme.primaryText)
                                primary: true
                                enabled: !backend.busy
                                onClicked: backend.detectInstalls()
                            }
                            ActionButton {
                                text: qsTr("Scan instances")
                                enabled: !backend.busy
                                onClicked: dashPage.detectInstances()
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: qsTr("DETECTED INSTALLATIONS"); color: Theme.tertiary; font.pixelSize: 7; font.weight: Font.Bold; font.letterSpacing: 1.1 }
                            Item { Layout.fillWidth: true }
                            Text { text: String(backend.installs.length); color: Theme.textDim; font.pixelSize: 8 }
                        }

                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            ColumnLayout {
                                width: parent.width
                                spacing: 5
                                Repeater {
                                    model: backend.installs
                                    delegate: AbstractButton {
                                        id: installRow
                                        required property var modelData
                                        required property int index
                                        Layout.fillWidth: true
                                        implicitHeight: 35
                                        Accessible.name: qsTr("Use %1").arg(modelData.profile || modelData.root)
                                        background: Rectangle {
                                            radius: 10
                                            color: installRow.modelData.exe === backend.exePath ? Qt.alpha(Theme.accent, 0.075) : Theme.glassSurface
                                            border.color: installRow.modelData.exe === backend.exePath ? Qt.alpha(Theme.accent, 0.22) : Theme.border
                                            Behavior on color { ColorAnimation { duration: Theme.motionDuration } }
                                        }
                                        contentItem: RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 9; spacing: 8
                                            Image { width: 16; height: 16; source: Icons.icon(Icons.dashboard, Theme.accentText); sourceSize: Qt.size(16, 16) }
                                            ColumnLayout {
                                                Layout.fillWidth: true; spacing: 1
                                                Text { Layout.fillWidth: true; text: installRow.modelData.profile || qsTr("BlueStacks profile"); textFormat: Text.PlainText; color: Theme.text; font.pixelSize: 9; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                                Text { Layout.fillWidth: true; text: installRow.modelData.root || installRow.modelData.exe || ""; textFormat: Text.PlainText; color: Theme.textDim; font.pixelSize: 7; elide: Text.ElideMiddle }
                                            }
                                            Text { text: installRow.modelData.exe === backend.exePath ? "✓" : "↗"; color: Theme.accentText; font.pixelSize: 11; font.weight: Font.Bold }
                                        }
                                        onClicked: backend.useInstall(index)
                                    }
                                }
                                Text {
                                    visible: backend.installs.length === 0
                                    Layout.fillWidth: true
                                    text: qsTr("No installations detected. Detection is manual; nothing scans on page entry.")
                                    color: Theme.textDim
                                    font.pixelSize: 9
                                    wrapMode: Text.Wrap
                                }
                            }
                        }
                    }
                }

                GlassPanel {
                    objectName: "backupRestoreCard"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 300
                    backdropSource: dashPage.backdropSource
                    padding: 19
                    cornerRadius: 20

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 9
                        RowLayout {
                            Layout.fillWidth: true; spacing: 10
                            Rectangle {
                                Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 12
                                color: Qt.alpha(Theme.accentAlt, 0.14); border.color: Theme.borderStrong
                                Image { anchors.centerIn: parent; width: 19; height: 19; source: Icons.icon(Icons.backup, Theme.accentText); sourceSize: Qt.size(19, 19) }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 3
                                Text { text: qsTr("RECOVERY"); color: Theme.accentText; font.pixelSize: 8; font.weight: Font.Bold; font.letterSpacing: 1.45 }
                                Text { text: qsTr("Backup & restore"); color: Theme.text; font.family: Theme.headingFont; font.pixelSize: 16; font.weight: Font.DemiBold }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 90
                            radius: 15
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.alpha(Theme.accent, 0.11) }
                                GradientStop { position: 1.0; color: Qt.alpha(Theme.accentAlt, 0.055) }
                            }
                            border.color: Qt.alpha(Theme.accentAlt, 0.19)
                            RowLayout {
                                anchors.fill: parent; anchors.margins: 11; spacing: 10
                                Rectangle {
                                    Layout.preferredWidth: 42; Layout.preferredHeight: 42; radius: 14
                                    color: Theme.glassSurface; border.color: Theme.borderStrong
                                    Image { anchors.centerIn: parent; width: 22; height: 22; source: Icons.icon(Icons.backup, Theme.accentText); sourceSize: Qt.size(22, 22) }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 5
                                    Text { text: qsTr("PLAYER BACKUP"); color: Theme.tertiary; font.pixelSize: 7; font.weight: Font.Bold; font.letterSpacing: 1.1 }
                                    Text { text: "HD-Player.exe.bak"; color: Theme.text; font.family: Theme.monoFont; font.pixelSize: 10; font.weight: Font.DemiBold; elide: Text.ElideMiddle }
                                    Text { Layout.fillWidth: true; text: qsTr("The patch engine preserves the adjacent original before writes."); color: Theme.textDim; font.pixelSize: 8; wrapMode: Text.Wrap }
                                }
                                Rectangle { width: 22; height: 22; radius: 11; color: Qt.alpha(Theme.ready, 0.13); border.color: Qt.alpha(Theme.ready, 0.3); Text { anchors.centerIn: parent; text: "✓"; color: Theme.ready; font.pixelSize: 11; font.weight: Font.Bold } }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("The native engine streams the saved copy and commits an atomic replacement. If reading or commit fails, the current executable is left untouched.")
                            color: Theme.textDim; font.pixelSize: 9; wrapMode: Text.Wrap; lineHeight: 1.35
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            LiquidButton {
                                Layout.fillWidth: true; Layout.minimumWidth: 150
                                text: qsTr("Restore from .bak")
                                iconSource: Icons.icon(Icons.backup, Theme.primaryText)
                                primary: true
                                enabled: !!backend.exePath && !backend.busy
                                onClicked: restoreDialog.open()
                            }
                            ActionButton {
                                Layout.fillWidth: true; Layout.minimumWidth: 130
                                text: qsTr("Open recovery history")
                                enabled: !backend.busy
                                onClicked: dashPage.navigate(11)
                            }
                        }
                        Text { Layout.fillWidth: true; text: qsTr("Close all emulator instances before recovery."); color: Theme.tertiary; font.pixelSize: 8; horizontalAlignment: Text.AlignHCenter }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: scroll.availableWidth > 1000 ? 4 : 2
                columnSpacing: 10; rowSpacing: 10
                Metric { Layout.fillWidth: true; caption: qsTr("Installations"); value: String(backend.installs.length) }
                Metric { Layout.fillWidth: true; caption: qsTr("Resources scanned"); value: String(backend.resourceInfos.length) }
                Metric { Layout.fillWidth: true; caption: qsTr("Queued operations"); value: String(backend.workspaceOperations.length) }
                Metric { Layout.fillWidth: true; caption: qsTr("Player theme"); value: backend.themeFound ? qsTr("Loaded") : qsTr("Not loaded") }
            }

            Card {
                Layout.fillWidth: true
                ColumnLayout {
                    width: parent.width; spacing: 12
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: qsTr("Target paths & instances"); color: Theme.text; font.family: Theme.headingFont; font.pixelSize: 16; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        ActionButton { text: qsTr("Detect instances"); enabled: !backend.busy; onClicked: dashPage.detectInstances() }
                    }
                    PathRow { Layout.fillWidth: true; label: qsTr("HD-Player.exe"); text: backend.exePath; onLoad: backend.exePath = text }
                    PathRow { Layout.fillWidth: true; label: qsTr("FPS slider DLL"); text: backend.dllPath; onLoad: { settings.fpsAutoDetect = false; backend.dllPath = text; } }
                    Flow {
                        objectName: "studioInstanceFlow"
                        Layout.fillWidth: true
                        spacing: 7
                        Repeater {
                            model: dashPage.instances
                            delegate: Text { required property var modelData; text: modelData.display || modelData.name; textFormat: Text.PlainText; color: Theme.accentText; font.pixelSize: 11 }
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: restoreDialog
        anchors.centerIn: parent
        modal: true
        title: qsTr("Restore the player backup?")
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: Label {
            width: 390
            text: qsTr("Close all emulator instances first. The native engine reads the adjacent .bak file and replaces the target atomically. If the read or commit fails, the current executable remains untouched.")
            color: Theme.textDim
            wrapMode: Text.Wrap
        }
        onAccepted: {
            const response = backend.restoreBackup(backend.exePath);
            dashPage.notify(response && response.msg ? response.msg : qsTr("Backup restore finished."));
        }
    }
}
