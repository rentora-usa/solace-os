import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// Solace Store: browse, install, update and remove apps from Flathub.
// Installs keep running after the window closes; a notification says when they're done.
LazyLoader {
    active: Ui.storeOpen

    PanelWindow {
        id: win
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        property string page: "discover"
        property string query: ""
        readonly property var detail: Ui.storeApp ? (Store.byId[Ui.storeApp] ?? null) : null
        readonly property var cat: Store.categories.find(c => c.id === page) ?? null

        // What the grid shows for the current page.
        readonly property var items: {
            if (query.trim().length > 0) return Store.search(query);
            if (page === "discover") return Store.picks.map(id => Store.byId[id]).filter(a => a);
            if (page === "installed") return Object.keys(Store.installed).map(id => Store.byId[id] ?? Store.installed[id]).sort((a, b) => a.name.localeCompare(b.name));
            if (page === "updates") return Store.updates.map(u => Store.byId[u.id] ?? u);
            if (cat) {
                const list = Store.apps.filter(a => Store.inCategory(a, cat));
                return list.filter(a => a.verified).concat(list.filter(a => !a.verified));
            }
            return [];
        }

        Component.onCompleted: {
            if (!Store.loadedOnce) Store.load(false);
            Store.refreshInstalled();
            Store.checkUpdates();
        }

        function iconSource(app) {
            const i = app?.icon ?? "";
            return i.startsWith("/") ? "file://" + i : i;
        }
        function go(p) { page = p; query = ""; Ui.storeApp = ""; search.text = ""; grid.contentY = grid.originY; }

        Rectangle {
            anchors.fill: parent
            color: Theme.scrim
            MouseArea { anchors.fill: parent; onClicked: Ui.storeOpen = false }
        }

        Surface {
            id: card
            width: Math.min(1180, win.width - 80)
            height: Math.min(780, win.height - 110)
            anchors.centerIn: parent
            anchors.verticalCenterOffset: shown ? 0 : 16
            scale: shown ? 1 : 0.97
            opacity: shown ? 1 : 0
            radius: Theme.rLg
            property bool shown: false
            Component.onCompleted: {
                shown = true;
                if (Ui.storeQuery) { search.text = Ui.storeQuery; Ui.storeQuery = ""; }
                search.focusInput();
            }
            Behavior on scale { NumberAnimation { duration: Theme.motion(300); easing.type: Easing.OutCubic } }
            Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: Theme.motion(240); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(180) } }
            focus: true
            Keys.onEscapePressed: { if (Ui.storeApp) Ui.storeApp = ""; else Ui.storeOpen = false; }

            MouseArea { anchors.fill: parent }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // ------------------------------------------------ sidebar
                Rectangle {
                    Layout.fillHeight: true
                    implicitWidth: 230
                    color: Theme.alpha(Theme.elev2, 0.5)
                    radius: Theme.rLg
                    Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: Theme.rLg; color: parent.color }
                    Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: 1; color: Theme.border }

                    ColumnLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 2

                        RowLayout {
                            Layout.margins: 6
                            Layout.bottomMargin: 12
                            spacing: 9
                            Rectangle {
                                implicitWidth: 26; implicitHeight: 26; radius: 8
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Theme.accent }
                                    GradientStop { position: 1; color: Theme.accent2 }
                                }
                                Icon { anchors.centerIn: parent; name: "shopping_bag"; size: 16; fill: 1; color: Theme.accentInk }
                            }
                            Label { text: "Store"; role: "display"; font.pixelSize: 17 }
                        }

                        Repeater {
                            model: [
                                { id: "discover", icon: "explore", label: "Discover" },
                                ...Store.categories.map(c => ({ id: c.id, icon: c.icon, label: c.label })),
                                { id: "", icon: "", label: "" },
                                { id: "installed", icon: "download_done", label: "Installed" },
                                { id: "updates", icon: "update", label: "Updates" }
                            ]
                            Item {
                                id: nav
                                required property var modelData
                                readonly property bool sel: win.page === modelData.id && !win.query && !Ui.storeApp
                                Layout.fillWidth: true
                                implicitHeight: modelData.id ? 34 : 14
                                Rectangle { visible: !nav.modelData.id; anchors.centerIn: parent; width: parent.width - 20; height: 1; color: Theme.border }
                                Rectangle {
                                    visible: !!nav.modelData.id
                                    anchors.fill: parent
                                    radius: 7
                                    color: nav.sel ? Theme.accentSoft : navMouse.containsMouse ? Theme.alpha(Theme.text, 0.05) : "transparent"
                                    Behavior on color { ColorAnimation { duration: Theme.motion(120) } }
                                    RowLayout {
                                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                        spacing: 10
                                        Icon { name: nav.modelData.icon; size: 18; fill: nav.sel ? 1 : 0; color: nav.sel ? Theme.accent : Theme.dim }
                                        Label { Layout.fillWidth: true; text: nav.modelData.label; color: nav.sel ? Theme.text : Theme.dim; font.weight: nav.sel ? Font.DemiBold : Font.Normal }
                                        Rectangle {
                                            readonly property int n: nav.modelData.id === "updates" ? Store.updates.length : 0
                                            visible: n > 0
                                            implicitWidth: Math.max(20, badge.implicitWidth + 10); implicitHeight: 18; radius: 9
                                            color: Theme.accent
                                            Label { id: badge; anchors.centerIn: parent; text: parent.n; color: Theme.accentInk; font.pixelSize: 11; font.weight: Font.Bold }
                                        }
                                    }
                                    MouseArea { id: navMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.go(nav.modelData.id) }
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                        // Running job
                        Surface {
                            visible: Store.busy
                            shadow: false
                            level: 2
                            Layout.fillWidth: true
                            implicitHeight: jobCol.implicitHeight + 20
                            ColumnLayout {
                                id: jobCol
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                                spacing: 6
                                Label { Layout.fillWidth: true; text: Store.status; font.pixelSize: 12 }
                                ProgressLine { Layout.fillWidth: true; value: Store.fraction > 0 ? Store.fraction : -1 }
                                Label { visible: Store.queue.length > 1; text: (Store.queue.length - 1) + " more waiting"; dim: true; font.pixelSize: 11 }
                            }
                        }
                        Label { Layout.margins: 6; text: "Apps from Flathub · sandboxed"; role: "mono"; dim: true; font.pixelSize: 11 }
                    }
                }

                // ------------------------------------------------ content
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // search bar
                    RowLayout {
                        id: top
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24; rightMargin: 60 }
                        spacing: 10
                        IconButton {
                            visible: !!Ui.storeApp
                            icon: "arrow_back"
                            onClicked: Ui.storeApp = ""
                        }
                        TextBox {
                            id: search
                            Layout.fillWidth: true
                            implicitHeight: 40
                            icon: "search"
                            placeholder: "Search apps"
                            onTextChanged: { win.query = text; if (text.length) Ui.storeApp = ""; }
                            onAccepted: if (win.items.length) Ui.storeApp = win.items[0].id
                        }
                    }

                    // ---------------- grid (all list pages)
                    GridView {
                        id: grid
                        visible: !Ui.storeApp
                        anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: parent.bottom; leftMargin: 24; rightMargin: 12; topMargin: 14 }
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        readonly property int cols: Math.max(1, Math.floor((width - 12) / 290))
                        cellWidth: (width - 12) / cols
                        cellHeight: 120
                        model: win.items
                        cacheBuffer: 600

                        header: Item {
                            width: grid.width - 12
                            height: hdr.implicitHeight + 16
                            ColumnLayout {
                                id: hdr
                                width: parent.width
                                spacing: 14

                                // Discover: banner + category tiles
                                Rectangle {
                                    visible: win.page === "discover" && !win.query
                                    Layout.fillWidth: true
                                    implicitHeight: 150
                                    radius: Theme.rMd
                                    clip: true
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: Theme.alpha(Theme.accent, 0.35) }
                                        GradientStop { position: 1; color: Theme.alpha(Theme.accent2, 0.30) }
                                    }
                                    border.width: 1; border.color: Theme.border
                                    Icon { anchors { right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter } name: "shopping_bag"; size: 120; fill: 1; color: Theme.alpha(Theme.text, 0.08) }
                                    ColumnLayout {
                                        anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 26 }
                                        spacing: 4
                                        Label { text: "Solace picks"; role: "eyebrow"; color: Theme.accent }
                                        Label { text: "Get the apps you need"; role: "display"; font.pixelSize: 26; font.weight: Font.Bold }
                                        Label { text: Store.apps.length ? Store.apps.length.toLocaleString() + " apps, each in its own sandbox. Installs keep going if you close the Store." : "Apps from Flathub, each in its own sandbox."; dim: true }
                                    }
                                }
                                GridLayout {
                                    visible: win.page === "discover" && !win.query
                                    Layout.fillWidth: true
                                    columns: 4
                                    columnSpacing: 10; rowSpacing: 10
                                    Repeater {
                                        model: Store.categories
                                        Rectangle {
                                            id: tile
                                            required property var modelData
                                            required property int index
                                            Layout.fillWidth: true
                                            implicitHeight: 58
                                            radius: Theme.rMd
                                            color: tileMouse.containsMouse ? Theme.elev2 : Theme.alpha(Theme.elev2, 0.55)
                                            border.width: 1; border.color: Theme.border
                                            scale: tileMouse.pressed ? 0.97 : 1
                                            Behavior on scale { NumberAnimation { duration: Theme.motion(120) } }
                                            RowLayout {
                                                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                                spacing: 10
                                                Icon { name: tile.modelData.icon; size: 22; fill: 1; color: tile.index % 2 ? Theme.accent2 : Theme.accent }
                                                Label { Layout.fillWidth: true; text: tile.modelData.label; font.weight: Font.DemiBold }
                                            }
                                            MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.go(tile.modelData.id) }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 6
                                    Label {
                                        Layout.fillWidth: true
                                        role: "display"; font.pixelSize: 20
                                        text: win.query ? "Results for “" + win.query + "”"
                                            : win.page === "discover" ? "Popular apps"
                                            : win.page === "installed" ? "Installed"
                                            : win.page === "updates" ? "Updates"
                                            : (win.cat?.label ?? "")
                                    }
                                    SettingButton {
                                        visible: win.page === "updates" && !win.query && Store.updates.length > 0
                                        text: "Update all"; icon: "system_update_alt"; primary: true
                                        onClicked: Store.updateAll()
                                    }
                                    SettingButton {
                                        visible: win.page === "updates" && !win.query
                                        text: "Check again"; icon: "refresh"
                                        onClicked: Store.checkUpdates()
                                    }
                                }
                                // empty / loading states
                                Label {
                                    visible: win.items.length === 0
                                    Layout.fillWidth: true
                                    Layout.topMargin: 30
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    dim: true
                                    text: Store.loading && !Store.apps.length ? "Loading the catalog…"
                                        : Store.failed && !Store.apps.length ? "Couldn't load apps. Check your internet connection."
                                        : win.query ? "No apps match “" + win.query + "”."
                                        : win.page === "updates" ? "Everything is up to date."
                                        : win.page === "installed" ? "No apps installed from the Store yet."
                                        : "Nothing here yet."
                                }
                                ProgressLine { visible: Store.loading && !Store.apps.length; Layout.fillWidth: true; Layout.leftMargin: 120; Layout.rightMargin: 120 }
                                SettingButton {
                                    visible: Store.failed && !Store.apps.length && !Store.loading
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "Try again"; icon: "refresh"
                                    onClicked: Store.load(true)
                                }
                            }
                        }

                        delegate: Item {
                            id: cell
                            required property var modelData
                            required property int index
                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                id: appCard
                                anchors { fill: parent; rightMargin: 12; bottomMargin: 12 }
                                radius: Theme.rMd
                                color: cardMouse.containsMouse ? Theme.elev2 : Theme.alpha(Theme.elev2, 0.45)
                                border.width: 1; border.color: Theme.border
                                Behavior on color { ColorAnimation { duration: Theme.motion(120) } }
                                // gentle staggered fade-in
                                opacity: 0
                                Component.onCompleted: fadeIn.start()
                                NumberAnimation { id: fadeIn; target: appCard; property: "opacity"; to: 1; duration: Theme.motion(220 + Math.min(cell.index, 12) * 25) }
                                transform: Translate { y: cardMouse.containsMouse ? -2 : 0; Behavior on y { NumberAnimation { duration: Theme.motion(160); easing.type: Easing.OutCubic } } }

                                MouseArea { id: cardMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.storeApp = cell.modelData.id }

                                RowLayout {
                                    anchors { fill: parent; margins: 14 }
                                    spacing: 12
                                    StoreAppIcon { app: cell.modelData; size: 52; Layout.alignment: Qt.AlignTop }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignTop
                                        spacing: 2
                                        // name, then the verified badge right after it
                                        Item {
                                            Layout.fillWidth: true
                                            implicitHeight: nameLabel.implicitHeight
                                            Label {
                                                id: nameLabel
                                                width: Math.min(implicitWidth, parent.width - (verifiedBadge.visible ? 18 : 0))
                                                text: cell.modelData.name
                                                font.weight: Font.DemiBold; font.pixelSize: 14
                                            }
                                            Icon {
                                                id: verifiedBadge
                                                visible: !!cell.modelData.verified
                                                x: nameLabel.width + 4
                                                anchors.verticalCenter: nameLabel.verticalCenter
                                                name: "verified"; size: 14; fill: 1; color: Theme.accent2
                                            }
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            text: cell.modelData.summary ?? ""
                                            dim: true; font.pixelSize: 12
                                            wrapMode: Text.Wrap; maximumLineCount: 2
                                        }
                                        Item { Layout.fillHeight: true }
                                        StoreAction { app: cell.modelData; compact: true }
                                    }
                                }
                            }
                        }
                    }

                    // ---------------- app details
                    Flickable {
                        id: detailView
                        visible: !!Ui.storeApp
                        anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: parent.bottom; topMargin: 14 }
                        contentHeight: dcol.implicitHeight + 40
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        onVisibleChanged: if (visible) { contentY = 0; detailIn.restart(); }
                        readonly property var app: win.detail ?? (Ui.storeApp ? (Store.installed[Ui.storeApp] ?? { id: Ui.storeApp, name: Ui.storeApp }) : null)

                        ColumnLayout {
                            id: dcol
                            x: 24
                            width: detailView.width - 48
                            spacing: 18
                            transform: Translate { id: detailShift }
                            ParallelAnimation {
                                id: detailIn
                                NumberAnimation { target: dcol; property: "opacity"; from: 0; to: 1; duration: Theme.motion(200) }
                                NumberAnimation { target: detailShift; property: "y"; from: 12; to: 0; duration: Theme.motion(300); easing.type: Easing.OutCubic }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 18
                                StoreAppIcon { app: detailView.app; size: 96 }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Label { text: detailView.app?.name ?? ""; role: "display"; font.pixelSize: 28; font.weight: Font.Bold; Layout.fillWidth: true }
                                    RowLayout {
                                        spacing: 6
                                        Label { text: detailView.app?.developer || "Unknown developer"; dim: true }
                                        Icon { visible: !!detailView.app?.verified; name: "verified"; size: 15; fill: 1; color: Theme.accent2 }
                                        Label { visible: !!detailView.app?.verified; text: "Verified"; color: Theme.accent2; font.pixelSize: 12 }
                                    }
                                    Label { text: detailView.app?.summary ?? ""; Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 14 }
                                }
                                StoreAction { app: detailView.app; Layout.alignment: Qt.AlignTop }
                            }

                            // screenshots
                            ListView {
                                id: shots
                                visible: (detailView.app?.screenshots?.length ?? 0) > 0
                                Layout.fillWidth: true
                                implicitHeight: 300
                                orientation: ListView.Horizontal
                                spacing: 12
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                model: detailView.app?.screenshots ?? []
                                delegate: Rectangle {
                                    required property var modelData
                                    height: shots.height
                                    width: img.status === Image.Ready ? Math.min(shots.height * img.implicitWidth / Math.max(1, img.implicitHeight), shots.width * 0.85) : shots.height * 16 / 10
                                    radius: Theme.rMd
                                    color: Theme.elev2
                                    clip: true
                                    Image {
                                        id: img
                                        anchors.fill: parent
                                        source: parent.modelData
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        opacity: status === Image.Ready ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: Theme.motion(250) } }
                                    }
                                    ProgressLine { visible: img.status === Image.Loading; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 60 } }
                                }
                            }

                            Label {
                                visible: text.length > 0
                                Layout.fillWidth: true
                                text: detailView.app?.description ?? ""
                                wrapMode: Text.Wrap
                                lineHeight: 1.25
                                elide: Text.ElideNone
                            }

                            // facts
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 4
                                columnSpacing: 10; rowSpacing: 10
                                Repeater {
                                    model: [
                                        { icon: "new_releases", label: "Version", value: Store.installed[detailView.app?.id]?.version || detailView.app?.version || "—" },
                                        { icon: "hard_drive", label: "Size on disk", value: Store.size(Store.installed[detailView.app?.id]?.size) || "—" },
                                        { icon: "gavel", label: "License", value: (detailView.app?.license || "—").replace("LicenseRef-proprietary", "Proprietary") },
                                        { icon: "shield", label: "Sandbox", value: "Flatpak · Flathub" }
                                    ]
                                    Surface {
                                        required property var modelData
                                        shadow: false
                                        level: 2
                                        Layout.fillWidth: true
                                        implicitHeight: 64
                                        ColumnLayout {
                                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                                            spacing: 2
                                            RowLayout { spacing: 6; Icon { name: modelData.icon; size: 14; color: Theme.dim } Label { text: modelData.label; role: "eyebrow"; dim: true; font.pixelSize: 10 } }
                                            Label { Layout.fillWidth: true; text: modelData.value; font.weight: Font.DemiBold }
                                        }
                                    }
                                }
                            }
                            RowLayout {
                                spacing: 8
                                SettingButton { visible: !!detailView.app?.homepage; text: "Website"; icon: "open_in_new"; onClicked: { Ui.storeOpen = false; Quickshell.execDetached(["xdg-open", detailView.app.homepage]); } }
                                SettingButton { text: "Flathub page"; icon: "public"; onClicked: { Ui.storeOpen = false; Quickshell.execDetached(["xdg-open", "https://flathub.org/apps/" + detailView.app.id]); } }
                                Item { Layout.fillWidth: true }
                                Label { text: detailView.app?.id ?? ""; role: "mono"; dim: true; font.pixelSize: 11 }
                            }
                        }
                    }
                }
            }

            IconButton {
                anchors { top: parent.top; right: parent.right; margins: 16 }
                icon: "close"
                onClicked: Ui.storeOpen = false
            }
        }

    }
}
