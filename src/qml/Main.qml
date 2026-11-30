import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Window
import BSICustomizer
import "Icons.js" as Icons
import "WindowGeometry.js" as WindowGeometry

ApplicationWindow {
    onClosing: (close) => { if (backend.busy) close.accepted = false; }

    id: window
    width: 1420
    height: 920
    minimumWidth: 980
    minimumHeight: 640
    function fitToAvailableScreen() {
        const bounds = { x: Screen.virtualX, y: Screen.virtualY,
                         width: Screen.desktopAvailableWidth, height: Screen.desktopAvailableHeight };
        const fitted = WindowGeometry.initialGeometry(bounds);
        minimumWidth = fitted.minimumWidth;
        minimumHeight = fitted.minimumHeight;
        width = fitted.width;
        height = fitted.height;
        x = fitted.x;
        y = fitted.y;
    }

    Component.onCompleted: fitToAvailableScreen()

    function runSelftest() {
        // This is a shell check only; native engine tests live in --selftest.
        const ok = typeof window.navigatePage === "function"
                   && pages.count === window.featurePages.length;
        toast.show(ok ? qsTr("Shell navigation check passed. Run --selftest for engine tests.")
                      : qsTr("Shell navigation check failed."));
    }
    visible: true
    // Premium-Optimizer chrome: frameless window with the app's own topbar and
    // control box (startSystemMove / startSystemResize keep native snap+resize).
    flags: Qt.Window | Qt.FramelessWindowHint
    title: qsTr("BlueStacks 5 / MSI 5 — BSI Customizer")
    color: Theme.window
    font.family: Theme.bodyFont
    font.pixelSize: 13
    palette.window: Theme.window
    palette.windowText: Theme.text
    palette.text: Theme.text
    palette.base: Theme.cardLow
    palette.button: Theme.card
    palette.buttonText: Theme.text
    palette.highlight: Theme.accent
    palette.highlightedText: Theme.primaryText
    palette.placeholderText: Theme.textDim

    Dialog {
        id: purgeCacheDialog
        anchors.centerIn: parent
        title: qsTr("Purge HD-Player cache?")
        width: 440
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: Label {
            text: qsTr("Close all emulator instances first. This removes only HD-Player cache folders in AppData. Settings, installed apps and emulator disks are kept.")
            wrapMode: Text.Wrap
        }
        onAccepted: {
            const r = backend.purgePlayerCache();
            toast.show(r.msg || qsTr("Cache purge finished."));
        }
    }

    // ---- probes used by the C++ --selftest (do not remove) ----
    property color testProbe: Theme.window
    property color testProbeAccent: Theme.accent

    property bool booted: false
    property bool compactNavigation: false

    // ONE production shell. Every page below is the original QML editor;
    // no HTML command adapter, parallel form state or native-editor switch.
    readonly property var featurePages: [
        { label: qsTr("Overview"), section: qsTr("CUSTOMIZE"), icon: Icons.dashboard },
        { label: qsTr("Color studio"), section: qsTr("CUSTOMIZE"), icon: Icons.theme },
        { label: qsTr("Resources"), section: qsTr("CUSTOMIZE"), icon: Icons.images },
        { label: qsTr("Performance"), section: qsTr("TWEAKS"), icon: Icons.fps },
        { label: qsTr("Integrity & safety"), section: qsTr("TWEAKS"), icon: Icons.integrity },
        { label: qsTr("Boot experience"), section: qsTr("TWEAKS"), icon: Icons.boot },
        { label: qsTr("Player interface"), section: qsTr("TWEAKS"), icon: Icons.extras },
        { label: qsTr("Discord presence"), section: qsTr("EXTRAS"), icon: Icons.presence },
        { label: qsTr("Animated presence"), section: qsTr("EXTRAS"), icon: Icons.animated },
        { label: qsTr("Patch workspace"), section: qsTr("DEVELOPER"), icon: Icons.workspace },
        { label: qsTr("Debloat & disk manager"), section: qsTr("SYSTEM"), icon: Icons.debloat },
        { label: qsTr("Backups"), section: qsTr("SYSTEM"), icon: Icons.backup },
        { label: qsTr("Add-ons"), section: qsTr("EXTRAS"), icon: Icons.addons },
        { label: qsTr("DLL patcher"), section: qsTr("TWEAKS"), icon: Icons.patcher }
    ]
    readonly property var pageNames: featurePages.map(p => p.label)
    property alias currentPage: pages.currentIndex
    readonly property var activePageInfo: featurePages[currentPage] || featurePages[0]
    function navigatePage(index) {
        if (Number.isInteger(index) && index >= 0 && index < featurePages.length)
            pages.currentIndex = index;
    }

    ControlCenterBackdrop {
        id: ambientBackdrop
        anchors.fill: parent
        animationAllowed: window.visible && window.active && window.visibility !== Window.Minimized
    }

    Rectangle {
        id: rail; objectName: "studioSidebar"
        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
        width: 260; color: Theme.glassRail; visible: auth.authorized
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.borderStrong }
        Rectangle { anchors.right: parent.right; anchors.rightMargin: 1; width: 1; height: parent.height; color: Theme.glassEdgeTop; opacity: 0.45 }
        RowLayout {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 20; anchors.rightMargin: 14; anchors.topMargin: 23
            spacing: 11
            Rectangle {
                Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 12
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha(Theme.accent, 0.24) }
                    GradientStop { position: 1.0; color: Qt.alpha(Theme.accentAlt, 0.13) }
                }
                border.color: Qt.alpha(Theme.highlight, 0.30)
                MicroLabel { anchors.centerIn: parent; text: "BSI"; color: Theme.text; font.pixelSize: 10; font.weight: Font.Bold }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 3
                Text { text: qsTr("BSI CUSTOMIZER"); color: Theme.text; font.family: Theme.headingFont; font.pixelSize: 11; font.weight: Font.Bold; elide: Text.ElideRight }
                MicroLabel { text: qsTr("DESKTOP WORKSPACE  /  4.0.1"); color: Theme.tertiary; font.pixelSize: 7; font.letterSpacing: .7 }
            }
        }
        ScrollView {
            id: navScroll
            anchors.top: parent.top; anchors.topMargin: 92; anchors.bottom: railFooter.top; anchors.bottomMargin: 12
            anchors.left: parent.left; anchors.right: parent.right
            contentWidth: availableWidth; clip: true; ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            Column {
                width: navScroll.availableWidth; spacing: window.compactNavigation ? 4 : 7
                Repeater {
                    model: [
                        {label:"CUSTOMIZE",icon:Icons.dashboard,route:0,children:[0,1,2]},
                        {label:"TWEAKS",icon:Icons.patcher,route:3,children:[3,4,5,6,13]},
                        {label:"EXTRAS",icon:Icons.addons,route:7,children:[7,8,12]},
                        {label:"SYSTEM",icon:Icons.debloat,route:10,children:[10,11]},
                        {label:"DEVELOPER",icon:Icons.workspace,route:9,children:[9]}
                    ]
                    delegate: Column {
                        id: navGroup
                        required property var modelData
                        required property int index
                        property bool expanded: false
                        readonly property bool selected: pages.currentIndex === modelData.route || modelData.children.indexOf(pages.currentIndex)>=0
                        Component.onCompleted: if (selected && modelData.children.length > 0) expanded = true
                        onSelectedChanged: if (selected && modelData.children.length > 0) expanded = true
                        width: parent.width; height: implicitHeight
                        spacing: window.compactNavigation ? 1 : 3
                        SidebarItem {
                            id: navButton
                            objectName: "navGroup" + navGroup.index
                            width: parent.width
                            height: window.compactNavigation ? 38 : 42
                            label: navGroup.modelData.label
                            iconPath: navGroup.modelData.icon
                            active: navGroup.selected
                            sectionItem: true
                            disclosure: navGroup.modelData.children.length > 0
                            disclosureExpanded: navGroup.expanded
                            onClicked: {
                                if (navGroup.modelData.children.length > 0)
                                    navGroup.expanded = !navGroup.expanded;
                                else
                                    window.navigatePage(navGroup.modelData.route);
                            }
                        }
                        Column {
                            width: parent.width; visible: height > 0; spacing: 2; clip: true
                            height: navGroup.expanded ? implicitHeight : 0
                            opacity: navGroup.expanded ? 1 : 0
                            enabled: navGroup.expanded
                            Behavior on height { NumberAnimation { duration: Theme.revealDuration; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: Theme.motionDuration } }
                            Repeater {
                                model: navGroup.modelData.children
                                SidebarItem {
                                    id: subButton
                                    required property int modelData
                                    objectName: "featureNav" + modelData
                                    width: parent.width
                                    height: window.compactNavigation ? 29 : 33
                                    label: window.featurePages[subButton.modelData].label
                                    iconPath: window.featurePages[subButton.modelData].icon
                                    active: pages.currentIndex === subButton.modelData
                                    compact: true
                                    onClicked: window.navigatePage(modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
        ColumnLayout {
            id: railFooter
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: 14
            spacing: 9
            Rectangle {
                objectName: "navigationDensitySelector"
                Layout.fillWidth: true
                Layout.preferredHeight: 36
                radius: 12
                color: Theme.glassSurface
                border.color: Theme.border
                RowLayout {
                    anchors.fill: parent; anchors.margins: 3; spacing: 3
                    Text {
                        Layout.leftMargin: 6
                        text: qsTr("DENSITY")
                        color: Theme.tertiary
                        font.pixelSize: 7
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                    }
                    Item { Layout.fillWidth: true }
                    AbstractButton {
                        Layout.preferredWidth: 67; Layout.fillHeight: true
                        Accessible.name: qsTr("Comfortable navigation density")
                        background: Rectangle {
                            radius: 9
                            color: !window.compactNavigation ? Qt.alpha(Theme.accent, 0.13) : "transparent"
                            border.color: !window.compactNavigation ? Qt.alpha(Theme.accent, 0.22) : "transparent"
                        }
                        contentItem: Text {
                            text: qsTr("COMFY")
                            color: !window.compactNavigation ? Theme.accentText : Theme.textDim
                            font.pixelSize: 7; font.weight: Font.Bold; font.letterSpacing: 0.35
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: window.compactNavigation = false
                    }
                    AbstractButton {
                        Layout.preferredWidth: 67; Layout.fillHeight: true
                        Accessible.name: qsTr("Compact navigation density")
                        background: Rectangle {
                            radius: 9
                            color: window.compactNavigation ? Qt.alpha(Theme.accent, 0.13) : "transparent"
                            border.color: window.compactNavigation ? Qt.alpha(Theme.accent, 0.22) : "transparent"
                        }
                        contentItem: Text {
                            text: qsTr("COMPACT")
                            color: window.compactNavigation ? Theme.accentText : Theme.textDim
                            font.pixelSize: 7; font.weight: Font.Bold; font.letterSpacing: 0.35
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: window.compactNavigation = true
                    }
                }
            }
            GlassPanel {
                Layout.fillWidth: true
                Layout.preferredHeight: 84
                backdropSource: ambientBackdrop
                padding: 9
                cornerRadius: 15
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        MicroLabel { text: qsTr("ACTIVE PROFILE"); font.pixelSize: 7; color: Theme.tertiary; font.letterSpacing: 1.0 }
                        Item { Layout.fillWidth: true }
                        Rectangle { width: 5; height: 5; radius: 3; color: Theme.ready; anchors.verticalCenter: parent.verticalCenter }
                        MicroLabel { text: qsTr("VERIFIED"); font.pixelSize: 7; color: Theme.ready }
                    }
                    StudioComboBox {
                        id: targetPicker; objectName: "shellTargetPicker"
                        Layout.fillWidth: true; implicitHeight: 31; font.pixelSize: 10
                        enabled: !backend.busy; model: backend.installs; textRole: "profile"
                        currentIndex: backend.installs.findIndex(i => i.exe === backend.exePath)
                        displayText: currentText || qsTr("Select player")
                        onActivated: backend.useInstall(currentIndex)
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                MicroLabel {
                    Layout.maximumWidth: 132
                    text: auth.savedUser.DisplayName || auth.savedUser.Username || qsTr("AUTH0 SESSION")
                    font.pixelSize: 7; color: Theme.tertiary; elide: Text.ElideRight
                }
                CircleButton { text: qsTr("Application menu"); glyph: "<circle cx='5' cy='12' r='1'/><circle cx='12' cy='12' r='1'/><circle cx='19' cy='12' r='1'/>"; onClicked: appMenu.popup() }
            }
        }
    }
    Item {
        id: topbar
        anchors.left: rail.right; anchors.right: parent.right; anchors.top: parent.top
        anchors.leftMargin: 32; anchors.rightMargin: 32; height: 104; visible: auth.authorized
        GlassPanel {
            anchors.fill: parent
            anchors.leftMargin: -14; anchors.rightMargin: -14
            anchors.topMargin: 18; anchors.bottomMargin: 18
            cornerRadius: 19
            padding: 0
            backdropSource: ambientBackdrop
            z: -1
        }
        MouseArea {
            anchors.fill: parent
            z: 0
            onPressed: window.startSystemMove()
            onDoubleClicked: window.visibility === Window.Maximized ? window.showNormal() : window.showMaximized()
        }
        RowLayout {
            anchors.fill: parent; spacing: 12; z: 1
            Rectangle {
                Layout.preferredWidth: 40; Layout.preferredHeight: 34; radius: 10
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.accentBright }
                    GradientStop { position: 1.0; color: Theme.accentDeep }
                }
                border.color: Qt.alpha(Theme.highlight, 0.7)
                Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 5; anchors.topMargin: 1; height: 1; color: Qt.alpha("#ffffff", 0.64) }
                MicroLabel { anchors.centerIn: parent; text: "BSI"; color: Theme.primaryText; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: .6 }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 5
                MicroLabel { text: qsTr("BSI CUSTOMIZER  /  %1").arg(window.activePageInfo.section); color: Theme.tertiary; font.pixelSize: 8; font.letterSpacing: 1.1 }
                Text { text: window.activePageInfo.label; color: Theme.text; font.family: Theme.headingFont; font.pixelSize: 17; font.weight: Font.DemiBold; font.letterSpacing: -.4; elide: Text.ElideRight }
            }
            Rectangle {
                objectName: "workspaceSegments"
                Layout.preferredWidth: 180; Layout.preferredHeight: 36
                radius: 18
                color: Qt.rgba(0, 0, 0, Theme.dark ? 0.22 : 0.08)
                border.color: Theme.border
                RowLayout {
                    anchors.fill: parent; anchors.margins: 3; spacing: 3
                    AbstractButton {
                        objectName: "segmentTheme"
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Accessible.name: qsTr("Theme")
                        background: Rectangle {
                            radius: 14
                            gradient: Gradient {
                                GradientStop { position: 0; color: pages.currentIndex === 1 ? Theme.accent : "transparent" }
                                GradientStop { position: 1; color: pages.currentIndex === 1 ? Theme.accentAlt : "transparent" }
                            }
                            border.color: pages.currentIndex === 1 ? Theme.highlight : "transparent"
                        }
                        contentItem: Text {
                            text: qsTr("Theme"); color: pages.currentIndex === 1 ? Theme.primaryText : Theme.textDim
                            font.family: Theme.bodyFont; font.pixelSize: 10; font.weight: Font.DemiBold
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: window.navigatePage(1)
                    }
                    AbstractButton {
                        objectName: "segmentInstallation"
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Accessible.name: qsTr("Installation")
                        background: Rectangle {
                            radius: 14
                            gradient: Gradient {
                                GradientStop { position: 0; color: pages.currentIndex === 0 ? Theme.accent : "transparent" }
                                GradientStop { position: 1; color: pages.currentIndex === 0 ? Theme.accentAlt : "transparent" }
                            }
                            border.color: pages.currentIndex === 0 ? Theme.highlight : "transparent"
                        }
                        contentItem: Text {
                            text: qsTr("Installation"); color: pages.currentIndex === 0 ? Theme.primaryText : Theme.textDim
                            font.family: Theme.bodyFont; font.pixelSize: 10; font.weight: Font.DemiBold
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: window.navigatePage(0)
                    }
                }
            }
            Rectangle {
                Layout.preferredWidth: 82; Layout.preferredHeight: 28; radius: 14
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.troughTop }
                    GradientStop { position: 1.0; color: Theme.troughBottom }
                }
                border.color: backend.busy ? Theme.border : "#38c8e86a"
                Row { anchors.centerIn: parent; spacing: 6
                    Rectangle { width: 6; height: 6; radius: 3; color: backend.busy ? Theme.warn : Theme.ready; anchors.verticalCenter: parent.verticalCenter }
                    MicroLabel { text: backend.busy ? qsTr("BUSY") : qsTr("READY"); font.pixelSize: 8; font.letterSpacing: .8; color: backend.busy ? Theme.warn : Theme.ready }
                }
            }
            LiquidButton {
                objectName: "premiumAction"
                text: qsTr("Premium")
                iconSource: Icons.icon(Icons.animated, Theme.primaryText)
                primary: true
                onClicked: { settingsPanel.currentTab = 2; settingsPanel.open(); }
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Open project information and links")
            }
            CircleButton { text: qsTr("Preview collection"); onClicked: { window.navigatePage(12); collectionPage.preview(); } }
            WinControls { appWindow: window; barHeight: 32 }
        }
    }
    Menu {
        id: appMenu
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.motionDuration } }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.motionDuration } }
        MenuItem { text: qsTr("Purge player cache…"); enabled: !backend.busy; onTriggered: purgeCacheDialog.open() }
        MenuItem {
            text: qsTr("Settings")
            enabled: !backend.busy
            onTriggered: { settingsPanel.currentTab = 0; settingsPanel.open(); }
        }
        MenuItem {
            text: qsTr("Updates")
            enabled: !backend.busy
            onTriggered: { settingsPanel.currentTab = 1; settingsPanel.open(); }
        }
        MenuItem {
            text: qsTr("About")
            enabled: !backend.busy
            onTriggered: { settingsPanel.currentTab = 2; settingsPanel.open(); }
        }
        MenuItem {
            text: qsTr("Selftest")
            enabled: !backend.busy
            onTriggered: runSelftest()
        }
        MenuItem { text: qsTr("Animated background"); checkable: true; checked: Theme.backgroundMotion; enabled: !Theme.reduceMotion; onTriggered: themes.backgroundMotion = checked }
        MenuItem { text: qsTr("Reduce motion"); checkable: true; checked: Theme.reduceMotion; onTriggered: themes.reduceMotion = checked }
        MenuSeparator {}
        MenuItem { text: qsTr("Sign out"); enabled: !backend.busy; onTriggered: auth.signOut() }
    }

    LoadingStrip {
        objectName: "shellLoadingStrip"
        anchors.left: rail.right; anchors.right: parent.right; anchors.top: topbar.bottom
        z: 10
        busy: auth.authorized && (backend.busy ||
              (pages.children[pages.currentIndex] && pages.children[pages.currentIndex].status === Loader.Loading))
        animationAllowed: window.active && window.visibility !== Window.Minimized
    }

    ColumnLayout {
        id: shell
        anchors.top: topbar.bottom; anchors.bottom: parent.bottom
        anchors.left: rail.right; anchors.right: parent.right
        anchors.leftMargin: 24; anchors.rightMargin: 24; anchors.bottomMargin: 18
        visible: auth.authorized
        spacing: 10
        UpdateBanner { Layout.fillWidth: true; Layout.preferredHeight: visible ? implicitHeight : 0 }
        StackLayout {
            id: pages
            currentIndex: 0
            objectName: "studioPageStack"
            Layout.fillWidth: true; Layout.fillHeight: true
            LazyFeature { objectName: "studioDashboardLoader"; pageIndex: 0; currentPage: pages.currentIndex; authorized: auth.authorized; backdropSource: ambientBackdrop; pageSource: Qt.resolvedUrl("pages/DashboardPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureTheme"; pageIndex: 1; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/ThemePage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureResources"; pageIndex: 2; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/ResourcesPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureFps"; pageIndex: 3; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/FpsPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureIntegrity"; pageIndex: 4; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/IntegrityPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureBoot"; pageIndex: 5; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/BootVideoPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureInterface"; pageIndex: 6; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/UiPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureRpc"; pageIndex: 7; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/RpcidPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureGif"; pageIndex: 8; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/GifRpcPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureWorkspace"; pageIndex: 9; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/WorkspacePage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureDebloat"; pageIndex: 10; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/DebloatPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureBackups"; pageIndex: 11; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/BackupsPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { id: collectionPage; objectName: "featureAddons"; pageIndex: 12; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/AddonsPage.qml"); onNotify: (msg) => toast.show(msg); onNavigate: (index) => window.navigatePage(index) }
            LazyFeature { objectName: "featureDllStartup"; pageIndex: 13; currentPage: pages.currentIndex; authorized: auth.authorized; pageSource: Qt.resolvedUrl("pages/DllStartupPage.qml"); onNotify: (msg) => toast.show(msg) }
        }
        LogPanel {
            id: logPanel
            Layout.fillWidth: true
            Layout.preferredHeight: logPanel.collapsed ? 83 : Math.min(190, window.height * 0.24)
        }
    }

    // ------------------------------------------------------------------
    // Resize edges for the frameless window (native edges while maximized).
    // ------------------------------------------------------------------
    MouseArea {
        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
        height: 6
        enabled: window.visibility !== Window.Maximized
        cursorShape: Qt.SizeVerCursor
        onPressed: window.startSystemResize(Qt.TopEdge)
    }
    MouseArea {
        anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right
        height: 6
        enabled: window.visibility !== Window.Maximized
        cursorShape: Qt.SizeVerCursor
        onPressed: window.startSystemResize(Qt.BottomEdge)
    }
    MouseArea {
        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
        width: 6
        enabled: window.visibility !== Window.Maximized
        cursorShape: Qt.SizeHorCursor
        onPressed: window.startSystemResize(Qt.LeftEdge)
    }
    MouseArea {
        anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
        width: 6
        enabled: window.visibility !== Window.Maximized
        cursorShape: Qt.SizeHorCursor
        onPressed: window.startSystemResize(Qt.RightEdge)
    }
    MouseArea {
        anchors.left: parent.left; anchors.top: parent.top
        width: 12; height: 12
        enabled: window.visibility !== Window.Maximized
        cursorShape: Qt.SizeFDiagCursor
        onPressed: window.startSystemResize(Qt.LeftEdge | Qt.TopEdge)
    }
    MouseArea {
        anchors.right: parent.right; anchors.top: parent.top
        width: 12; height: 12
        enabled: window.visibility !== Window.Maximized
        cursorShape: Qt.SizeBDiagCursor
        onPressed: window.startSystemResize(Qt.RightEdge | Qt.TopEdge)
    }
    MouseArea {
        anchors.left: parent.left; anchors.bottom: parent.bottom
        width: 12; height: 12
        enabled: window.visibility !== Window.Maximized
        cursorShape: Qt.SizeBDiagCursor
        onPressed: window.startSystemResize(Qt.LeftEdge | Qt.BottomEdge)
    }
    MouseArea {
        anchors.right: parent.right; anchors.bottom: parent.bottom
        width: 12; height: 12
        enabled: window.visibility !== Window.Maximized
        cursorShape: Qt.SizeFDiagCursor
        onPressed: window.startSystemResize(Qt.RightEdge | Qt.BottomEdge)
    }

    // ------------------------------------------------------------------
    // The sign-in gate. The card is up first; nothing behind it is usable
    // until AuthManager verifies the Auth0 sign-in (and Backend refuses
    // its actions either way).
    // ------------------------------------------------------------------
    LoginGate {
        id: loginGate
        anchors.fill: parent
        appWindow: window
        z: 3200
        visible: opacity > 0.01
        enabled: !auth.authorized
        opacity: auth.authorized ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.revealDuration } }
    }

    // Installation detection is an explicit Home action, not a startup scan.

    Toast {
        id: toast
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
    }

    SettingsPanel {
        id: settingsPanel
        objectName: "settingsPanel"
        onNotify: (message) => toast.show(message)
    }

    Connections {
        target: backend
        function onLog(message, color) { logPanel.append(message, color) }
    }

    // Busy is visible in the header. Engine serialization and per-action guards
    // remain authoritative; scrolling/navigation/reading never need a modal.
}
