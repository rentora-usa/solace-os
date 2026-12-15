import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Bluetooth
import qs.services
import qs.widgets

// Control center: quick toggles, sliders, notification history, power.
LazyLoader {
    active: Ui.controlOpen

    PanelWindow {
        id: win
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        MouseArea { anchors.fill: parent; onClicked: Ui.controlOpen = false }

        component Tile: Rectangle {
            id: tile
            property string icon
            property string title
            property string sub
            property bool on
            property bool moreVisible: true
            signal activated()
            signal more()
            Layout.fillWidth: true
            implicitHeight: 60
            radius: Theme.rMd
            color: on ? Theme.accent : tileMouse.containsMouse ? Theme.elev2 : Theme.alpha(Theme.elev2, 0.6)
            border.width: 1
            border.color: on ? "transparent" : Theme.borderSoft
            Behavior on color { ColorAnimation { duration: Theme.motion(160) } }
            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
                spacing: 10
                Icon { name: tile.icon; fill: tile.on ? 1 : 0; size: 20; color: tile.on ? Theme.accentInk : Theme.text }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label { Layout.fillWidth: true; text: tile.title; font.pixelSize: 13; font.weight: Font.DemiBold; color: tile.on ? Theme.accentInk : Theme.text }
                    Label { Layout.fillWidth: true; text: tile.sub; font.pixelSize: 11; color: tile.on ? Theme.alpha(Theme.accentInk, 0.75) : Theme.dim; visible: text.length > 0 }
                }
                Icon {
                    visible: tile.moreVisible
                    name: "chevron_right"; size: 18
                    color: tile.on ? Theme.alpha(Theme.accentInk, 0.7) : Theme.dim
                    MouseArea { anchors.fill: parent; anchors.margins: -10; z: 2; cursorShape: Qt.PointingHandCursor; onClicked: tile.more() }
                }
            }
            scale: tileMouse.pressed ? 0.97 : 1
            Behavior on scale { NumberAnimation { duration: Theme.motion(120); easing.type: Easing.OutCubic } }
            MouseArea {
                id: tileMouse; anchors.fill: parent; z: -1
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: m => m.button === Qt.RightButton ? tile.more() : tile.activated()
            }
        }

        Surface {
            id: panel
            width: 400
            anchors { top: parent.top; right: parent.right; bottom: parent.bottom; topMargin: 48; rightMargin: shown ? 10 : -20; bottomMargin: 10 }
            radius: Theme.rLg
            opacity: shown ? 1 : 0
            property bool shown: false
            Component.onCompleted: shown = true
            Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.motion(240); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(180) } }
            Keys.onEscapePressed: Ui.controlOpen = false
            focus: true

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 14

                // Header: date + snapshot
                RowLayout {
                    Layout.fillWidth: true
                    SystemClock { id: clock; precision: SystemClock.Minutes }
                    ColumnLayout {
                        spacing: 0
                        Label { text: Qt.formatDateTime(clock.date, Settings.opts.clock24 ? "HH:mm" : "h:mm"); role: "display"; font.pixelSize: 30; font.weight: Font.Bold }
                        Label { text: Qt.formatDateTime(clock.date, "dddd, MMMM d"); dim: true }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        implicitWidth: snapLabel.implicitWidth + 18; implicitHeight: 26
                        radius: 13
                        color: Theme.accentSoft
                        Label {
                            id: snapLabel
                            anchors.centerIn: parent
                            text: "snapshot " + Snapshots.snapNo(Snapshots.booted) + (Snapshots.staged ? "  ·  " + Snapshots.snapNo(Snapshots.staged) + " staged" : "")
                            role: "mono"; font.pixelSize: 11; color: Theme.accent
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Ui.closeAll(); Ui.settingsPage = "system"; Ui.settingsOpen = true; } }
                    }
                }

                // Quick tiles
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: 8; columnSpacing: 8
                    Tile {
                        icon: Hardware.netType === "ethernet" ? "lan" : "wifi"
                        title: Hardware.netType === "ethernet" ? "Wired" : "Wi-Fi"
                        sub: Hardware.netName || (Hardware.wifiEnabled ? "Not connected" : "Off")
                        on: Hardware.netType !== "none" || Hardware.wifiEnabled
                        onActivated: Hardware.setWifi(!Hardware.wifiEnabled)
                        onMore: { Ui.closeAll(); Ui.settingsPage = "network"; Ui.settingsOpen = true; }
                    }
                    Tile {
                        readonly property var ad: Bluetooth.defaultAdapter
                        readonly property var conn: (ad?.devices.values ?? []).filter(d => d.connected)
                        icon: "bluetooth"
                        title: "Bluetooth"
                        sub: !ad ? "Unavailable" : !ad.enabled ? "Off" : conn.length ? (conn[0].name || conn[0].deviceName) + (conn.length > 1 ? " +" + (conn.length - 1) : "") : "On"
                        on: ad?.enabled ?? false
                        onActivated: if (ad) ad.enabled = !ad.enabled
                        onMore: { Ui.closeAll(); Ui.settingsPage = "bluetooth"; Ui.settingsOpen = true; }
                    }
                    Tile {
                        icon: "nightlight"
                        title: "Night light"
                        sub: Settings.opts.nightLight ? "Warm after sunset" : "Off"
                        on: Settings.opts.nightLight
                        onActivated: Settings.opts.nightLight = !Settings.opts.nightLight
                        onMore: { Ui.closeAll(); Ui.settingsPage = "displays"; Ui.settingsOpen = true; }
                    }
                    Tile {
                        icon: "do_not_disturb_on"
                        title: "Do not disturb"
                        moreVisible: false
                        sub: Settings.opts.doNotDisturb ? "Popups silenced" : "Off"
                        on: Settings.opts.doNotDisturb
                        onActivated: Settings.opts.doNotDisturb = !Settings.opts.doNotDisturb
                    }
                    Tile {
                        icon: "coffee"
                        title: "Keep awake"
                        moreVisible: false
                        sub: Idle.caffeine ? "Won't lock or sleep" : "Off"
                        on: Idle.caffeine
                        onActivated: Idle.caffeine = !Idle.caffeine
                    }
                    Tile {
                        icon: "sports_esports"
                        title: "Game mode"
                        moreVisible: false
                        sub: GameMode.on ? "Full speed, quiet" : "Off"
                        on: GameMode.on
                        onActivated: GameMode.toggle()
                    }
                    Tile {
                        icon: Theme.isDay ? "light_mode" : "dark_mode"
                        Layout.columnSpan: 2
                        title: "Phase · " + Theme.phaseName
                        sub: Settings.opts.phaseAware ? "Following the sun" : "Locked"
                        on: Settings.opts.phaseAware
                        onActivated: Settings.opts.phaseAware ? Ui.togglePhase() : Ui.autoPhase()
                        onMore: { Ui.closeAll(); Ui.settingsPage = "appearance"; Ui.settingsOpen = true; }
                    }
                }

                // Quick actions
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        id: quick
                        readonly property var actions: [
                            { icon: "screenshot_region", label: "Screenshot", run: () => { Ui.closeAll(); Niri.action("screenshot"); } },
                            { icon: "content_paste", label: "Clipboard", run: () => { Ui.closeAll(); Ui.clipboardOpen = true; } },
                            { icon: "folder", label: "Files", run: () => { Ui.closeAll(); Quickshell.execDetached(["nautilus"]); } },
                            { icon: "terminal", label: "Terminal", run: () => { Ui.closeAll(); Quickshell.execDetached(["solace-terminal"]); } }
                        ]
                        model: actions
                        Rectangle {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: 58
                            radius: Theme.rMd
                            color: qa.containsMouse ? Theme.elev2 : Theme.alpha(Theme.elev2, 0.6)
                            border.width: 1; border.color: Theme.borderSoft
                            scale: qa.pressed ? 0.95 : 1
                            Behavior on scale { NumberAnimation { duration: Theme.motion(120); easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: Theme.motion(120) } }
                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 3
                                Icon { Layout.alignment: Qt.AlignHCenter; name: parent.parent.modelData.icon; size: 20; color: Theme.accent }
                                Label { Layout.alignment: Qt.AlignHCenter; text: parent.parent.modelData.label; font.pixelSize: 11; dim: true }
                            }
                            MouseArea { id: qa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: quick.actions[parent.index].run() }
                        }
                    }
                }


                // Sliders
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    SliderRow {
                        Layout.fillWidth: true
                        visible: Hardware.audioReady
                        icon: Hardware.volumeIcon
                        value: Hardware.muted ? 0 : Hardware.volume
                        onMoved: v => Hardware.setVolume(v)
                        onIconClicked: Hardware.toggleMute()
                    }
                    SliderRow {
                        Layout.fillWidth: true
                        visible: Hardware.hasBacklight
                        icon: "brightness_6"
                        value: Hardware.brightness
                        onMoved: v => Hardware.setBrightness(v)
                    }
                }

                // Now playing
                Rectangle {
                    id: mediaCard
                    visible: Media.hasPlayer
                    readonly property var p: Media.player
                    Layout.fillWidth: true
                    implicitHeight: 112
                    radius: Theme.rMd
                    clip: true
                    color: Theme.alpha(Theme.elev2, 0.6)
                    border.width: 1; border.color: Theme.borderSoft
                    // album art wash
                    Image {
                        anchors.fill: parent
                        source: mediaCard.p?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(200, 200)
                        opacity: 0.18
                        asynchronous: true
                    }
                    RowLayout {
                        anchors { fill: parent; margins: 12 }
                        spacing: 12
                        Rectangle {
                            implicitWidth: 86; implicitHeight: 86; radius: Theme.rSm + 2
                            color: Theme.accentSoft; clip: true
                            Icon { anchors.centerIn: parent; name: "music_note"; size: 32; color: Theme.accent; visible: cover.status !== Image.Ready }
                            Image { id: cover; anchors.fill: parent; source: mediaCard.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(172, 172); asynchronous: true }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            Label { Layout.fillWidth: true; text: mediaCard.p?.trackTitle ?? ""; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Label { Layout.fillWidth: true; text: mediaCard.p?.trackArtist || mediaCard.p?.identity || ""; dim: true; font.pixelSize: 12; elide: Text.ElideRight }
                            // seek bar
                            Rectangle {
                                visible: (mediaCard.p?.lengthSupported ?? false) && mediaCard.p.length > 0
                                Layout.fillWidth: true; Layout.topMargin: 4
                                implicitHeight: 4; radius: 2
                                color: Theme.alpha(Theme.text, 0.12)
                                Rectangle {
                                    height: parent.height; radius: 2; color: Theme.accent
                                    width: parent.width * Math.min(1, (mediaCard.p?.position ?? 0) / Math.max(1, mediaCard.p?.length ?? 1))
                                    Behavior on width { NumberAnimation { duration: Theme.motion(900) } }
                                }
                                MouseArea {
                                    anchors.fill: parent; anchors.margins: -6
                                    enabled: mediaCard.p?.canSeek ?? false
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: m => mediaCard.p.position = mediaCard.p.length * Math.max(0, Math.min(1, (m.x - 6) / (width - 12)))
                                }
                            }
                            RowLayout {
                                spacing: 2
                                IconButton { icon: "skip_previous"; iconSize: 20; enabled: mediaCard.p?.canGoPrevious ?? false; onClicked: mediaCard.p.previous() }
                                IconButton { icon: mediaCard.p?.isPlaying ? "pause" : "play_arrow"; iconSize: 22; active: true; onClicked: Media.toggle() }
                                IconButton { icon: "skip_next"; iconSize: 20; enabled: mediaCard.p?.canGoNext ?? false; onClicked: mediaCard.p.next() }
                                Item { Layout.fillWidth: true }
                                Label { role: "mono"; dim: true; font.pixelSize: 10; visible: (mediaCard.p?.lengthSupported ?? false) && mediaCard.p.length > 0; text: Media.time(mediaCard.p?.position) + " / " + Media.time(mediaCard.p?.length) }
                            }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }

                // Notifications
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Notifications"; role: "eyebrow"; dim: true }
                    Item { Layout.fillWidth: true }
                    Label {
                        visible: Notifs.count > 0
                        text: "Clear all"
                        color: Theme.accent
                        font.pixelSize: 12
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clearAll() }
                    }
                }

                // Notifications, grouped by app (newest group first).
                Flickable {
                    id: notifList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentHeight: groupsCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    property var expanded: ({})
                    readonly property var groups: {
                        const out = [];
                        const byApp = {};
                        for (const n of Notifs.history.slice().reverse()) {
                            const k = n.appName || "Other";
                            if (!byApp[k]) { byApp[k] = { app: k, items: [] }; out.push(byApp[k]); }
                            byApp[k].items.push(n);
                        }
                        return out;
                    }
                    ColumnLayout {
                        id: groupsCol
                        width: notifList.width
                        spacing: 10
                        Repeater {
                            model: notifList.groups
                            ColumnLayout {
                                id: grp
                                required property var modelData
                                readonly property bool open: !!notifList.expanded[modelData.app] || modelData.items.length === 1
                                Layout.fillWidth: true
                                spacing: 6
                                RowLayout {
                                    visible: grp.modelData.items.length > 1
                                    Layout.fillWidth: true
                                    Label { text: grp.modelData.app; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    Rectangle {
                                        implicitWidth: cnt.implicitWidth + 10; implicitHeight: 18; radius: 9
                                        color: Theme.accentSoft
                                        Label { id: cnt; anchors.centerIn: parent; text: grp.modelData.items.length; font.pixelSize: 10; color: Theme.accent }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Label {
                                        text: grp.open ? "Show less" : "Show all"
                                        font.pixelSize: 11; color: Theme.accent
                                        MouseArea {
                                            anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor
                                            onClicked: { const e = Object.assign({}, notifList.expanded); e[grp.modelData.app] = !grp.open; notifList.expanded = e; }
                                        }
                                    }
                                    IconButton { icon: "close"; iconSize: 14; onClicked: grp.modelData.items.slice().forEach(n => n.dismiss()) }
                                }
                                // collapsed: the newest card with a stacked edge behind it
                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: (grp.open ? stack.implicitHeight : first.implicitHeight + (grp.modelData.items.length > 1 ? 8 : 0))
                                    Behavior on implicitHeight { NumberAnimation { duration: Theme.motion(220); easing.type: Easing.OutCubic } }
                                    clip: true
                                    Rectangle {
                                        visible: !grp.open && grp.modelData.items.length > 1
                                        x: 10; y: 8; width: parent.width - 20; height: first.height
                                        radius: Theme.rMd; color: Theme.alpha(Theme.elev2, 0.4)
                                        border.width: 1; border.color: Theme.borderSoft
                                    }
                                    NotificationCard {
                                        id: first
                                        visible: !grp.open
                                        width: parent.width
                                        notif: grp.modelData.items[0]
                                        color: Theme.alpha(Theme.elev2, 0.9)
                                        onCloseRequested: notif.dismiss()
                                        MouseArea { anchors.fill: parent; z: -1; onClicked: { const e = Object.assign({}, notifList.expanded); e[grp.modelData.app] = true; notifList.expanded = e; } }
                                    }
                                    ColumnLayout {
                                        id: stack
                                        visible: grp.open
                                        width: parent.width
                                        spacing: 6
                                        Repeater {
                                            model: grp.open ? grp.modelData.items : []
                                            NotificationCard {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                notif: modelData
                                                color: Theme.alpha(Theme.elev2, 0.6)
                                                onCloseRequested: modelData.dismiss()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: Notifs.count === 0
                        spacing: 8
                        Icon { Layout.alignment: Qt.AlignHCenter; name: "notifications_paused"; size: 34; color: Theme.alpha(Theme.dim, 0.6) }
                        Label { Layout.alignment: Qt.AlignHCenter; text: "All caught up"; dim: true }
                    }
                }


                // Footer
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    IconButton { icon: "tune"; onClicked: { Ui.closeAll(); Ui.settingsOpen = true; } }
                    IconButton { icon: "lock"; onClicked: { Ui.closeAll(); Ui.locked = true; } }
                    Item { Layout.fillWidth: true }
                    IconButton { icon: "logout"; onClicked: Niri.quit() }
                    IconButton { icon: "restart_alt"; onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
                    IconButton { icon: "power_settings_new"; iconColor: Theme.danger; onClicked: Quickshell.execDetached(["systemctl", "poweroff"]) }
                }
            }
        }
    }
}
