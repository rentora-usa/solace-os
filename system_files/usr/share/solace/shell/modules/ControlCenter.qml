import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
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
            signal activated()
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
            }
            MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.activated() }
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
                    }
                    Tile {
                        icon: Theme.isDay ? "light_mode" : "dark_mode"
                        title: "Phase · " + Theme.phaseName
                        sub: Settings.opts.phaseAware ? "Following the sun" : "Locked. Tap to follow the sun"
                        on: Settings.opts.phaseAware
                        onActivated: Settings.opts.phaseAware ? Ui.togglePhase() : Ui.autoPhase()
                    }
                    Tile {
                        icon: "do_not_disturb_on"
                        title: "Do not disturb"
                        sub: Settings.opts.doNotDisturb ? "Popups silenced" : ""
                        on: Settings.opts.doNotDisturb
                        onActivated: Settings.opts.doNotDisturb = !Settings.opts.doNotDisturb
                    }
                    Tile {
                        icon: "motion_photos_off"
                        title: "Reduce motion"
                        on: Settings.opts.reduceMotion
                        onActivated: Settings.opts.reduceMotion = !Settings.opts.reduceMotion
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

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: Notifs.history.slice().reverse()
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: NotificationCard {
                        required property var modelData
                        notif: modelData
                        width: ListView.view.width
                        color: Theme.alpha(Theme.elev2, 0.6)
                        onCloseRequested: modelData.dismiss()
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
