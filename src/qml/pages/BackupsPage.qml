import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import BSICustomizer

Item {
    id: page
    signal notify(string message)
    property var entries: []

    function refreshSnapshots(showStatus) {
        const response = backend.workspace("history", {});
        page.entries = response.entries || [];
        if (showStatus !== false)
            page.notify(response.msg || "");
    }

    function restoreSelectedSnapshot() {
        const entry = page.entries[selection.currentIndex];
        if (!entry || backend.busy)
            return;
        const response = backend.workspace("restore", { id: entry.id });
        if (response.ok)
            page.refreshSnapshots(false);
        page.notify(response.msg || "");
    }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 24; spacing: 14
        Label { text: qsTr("Backups / Recovery"); color: Theme.text; font.family: Theme.headingFont; font.pixelSize: 26; font.bold: true }
        Label { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Theme.textDim; text: qsTr("Workspace and Add-ons retain transactional snapshots. Restore requires the exact post-patch EXE hash; an emulator update or unrelated edit blocks recovery. Legacy editor backups remain on their original pages.") }
        Card {
            Layout.fillWidth: true; Layout.fillHeight: true
            ColumnLayout {
                anchors.fill: parent; spacing: 12
                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    ActionButton { text: qsTr("Refresh snapshots"); enabled: !backend.busy; onClicked: page.refreshSnapshots() }
                    StudioComboBox { id: selection; Layout.fillWidth: true; model: page.entries; textRole: "id" }
                    ActionButton { text: qsTr("Restore selected snapshot…"); accent: true; enabled: selection.currentIndex >= 0 && !backend.busy; onClicked: confirmRestore.open() }
                }
                ScrollView { Layout.fillWidth: true; Layout.fillHeight: true
                    StudioTextArea { readOnly: true; selectByMouse: true; color: Theme.textDim; wrapMode: TextEdit.Wrap; text: selection.currentIndex >= 0 ? JSON.stringify(page.entries[selection.currentIndex], null, 2) : qsTr("Refresh to load snapshots. No file changes happen on page entry.") }
                }
            }
        }
    }
    Dialog {
        id: confirmRestore; anchors.centerIn: parent; modal: true; title: qsTr("Restore verified snapshot?")
        standardButtons: Dialog.Ok | Dialog.Cancel
        onAccepted: page.restoreSelectedSnapshot()
    }
}
