import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.services
import qs.widgets

// Top bar: brand + workspaces + window title | clock | phase, tray, status, notifications.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "solace-bar"
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: true; left: true; right: true }
    implicitHeight: 38
    exclusiveZone: 38
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        color: Theme.glass
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: Theme.border
        }
    }

    // ---------------------------------------------------------------- left
    RowLayout {
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 8

        // Brand: the Solace mark + wordmark. Opens the launcher.
        Rectangle {
            implicitWidth: brandRow.implicitWidth + 16
            implicitHeight: 28
            radius: Theme.rSm
            color: brandMouse.containsMouse ? Theme.alpha(Theme.text, 0.07) : "transparent"
            RowLayout {
                id: brandRow
                anchors.centerIn: parent
                spacing: 7
                LogoMark { size: 16 }
                Label { text: "solace"; role: "display"; font.pixelSize: 14 }
            }
            MouseArea {
                id: brandMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.openOnly("launcherOpen")
            }
        }

        // Workspaces on this output: pills that widen when active. Hover to see
        // which apps are on each, scroll to switch, right-click for the overview.
        Rectangle {
            id: wsBox
            readonly property bool peek: wsHover.hovered
            implicitWidth: wsRow.implicitWidth + 12
            implicitHeight: 24
            radius: 12
            color: peek ? Theme.alpha(Theme.text, 0.08) : Theme.alpha(Theme.text, 0.05)
            border.width: 1
            border.color: Theme.borderSoft
            Behavior on implicitWidth { NumberAnimation { duration: Theme.motion(220); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.motion(160) } }
            HoverHandler { id: wsHover }
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                property real acc: 0
                onWheel: ev => {
                    acc += ev.angleDelta.y;
                    if (Math.abs(acc) < 120) return;
                    Niri.action(acc > 0 ? "focus-workspace-up" : "focus-workspace-down");
                    acc = 0;
                }
            }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: Niri.action("toggle-overview") }

            Row {
                id: wsRow
                anchors.centerIn: parent
                spacing: 5
                Repeater {
                    model: Niri.workspacesOn(bar.modelData.name)
                    delegate: Rectangle {
                        id: ws
                        required property var modelData
                        readonly property var wins: Niri.windowsOnWorkspace(modelData.id)
                        readonly property bool occupied: wins.length > 0
                        readonly property bool active: modelData.is_active
                        readonly property bool showIcons: wsBox.peek && occupied
                        anchors.verticalCenter: parent.verticalCenter
                        height: showIcons ? 18 : 8
                        width: showIcons ? icons.implicitWidth + 10 : active ? 26 : 8
                        radius: height / 2
                        color: showIcons ? (active ? Theme.accentSoft : Theme.alpha(Theme.text, 0.06))
                             : active ? Theme.accent : occupied ? Theme.dim : Theme.alpha(Theme.dim, 0.35)
                        border.width: showIcons && active ? 1 : 0
                        border.color: Theme.alpha(Theme.accent, 0.6)
                        Behavior on width { NumberAnimation { duration: Theme.motion(220); easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: Theme.motion(220); easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: Theme.motion(220) } }
                        Row {
                            id: icons
                            anchors.centerIn: parent
                            spacing: 2
                            opacity: ws.showIcons ? 1 : 0
                            visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: Theme.motion(160) } }
                            Repeater {
                                model: ws.wins.slice(0, 4)
                                IconImage {
                                    required property var modelData
                                    implicitSize: 13
                                    source: {
                                        const id = modelData.app_id || "";
                                        const e = DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
                                        return Quickshell.iconPath(e?.icon ?? id, "application-x-executable");
                                    }
                                }
                            }
                            Label { visible: ws.wins.length > 4; text: "+" + (ws.wins.length - 4); font.pixelSize: 9; dim: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Niri.focusWorkspace(ws.modelData.idx)
                        }
                    }
                }
            }
        }

        Label {
            Layout.maximumWidth: Math.max(0, bar.width / 2 - 260)
            Layout.leftMargin: 4
            text: Niri.focusedWindow?.title ?? ""
            dim: true
            font.pixelSize: 12
        }
    }

    // ---------------------------------------------------------------- center: clock
    Rectangle {
        anchors.centerIn: parent
        implicitWidth: clockRow.implicitWidth + 22
        implicitHeight: 28
        radius: Theme.rSm
        color: clockMouse.containsMouse ? Theme.alpha(Theme.text, 0.07) : "transparent"

        SystemClock { id: clock; precision: SystemClock.Minutes }

        RowLayout {
            id: clockRow
            anchors.centerIn: parent
            spacing: 9
            Label {
                text: Qt.formatDateTime(clock.date, "ddd MMM d")
                dim: true
                font.pixelSize: 12
            }
            Label {
                text: Qt.formatDateTime(clock.date, Settings.opts.clock24 ? "HH:mm" : "h:mm")
                role: "display"
                font.pixelSize: 14
                font.features: ({ "tnum": 1 })
            }
        }
        MouseArea {
            id: clockMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Ui.openOnly("controlOpen")
        }
    }

    // ---------------------------------------------------------------- right
    RowLayout {
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 2

        // System tray (nm-applet, Discord, etc.)
        Repeater {
            model: SystemTray.items
            delegate: Rectangle {
                id: trayItem
                required property var modelData
                implicitWidth: 28; implicitHeight: 28
                radius: Theme.rSm
                color: trayMouse.containsMouse ? Theme.alpha(Theme.text, 0.07) : "transparent"
                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 16
                    source: trayItem.modelData.icon
                }
                MouseArea {
                    id: trayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: m => {
                        const item = trayItem.modelData;
                        if (m.button === Qt.RightButton || item.onlyMenu) {
                            if (item.hasMenu) {
                                const p = trayItem.mapToItem(null, 0, trayItem.height + 6);
                                item.display(bar, p.x, p.y);
                            }
                        } else {
                            item.activate();
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: SystemTray.items.values.length > 0
            implicitWidth: 1; implicitHeight: 16
            Layout.leftMargin: 4; Layout.rightMargin: 4
            color: Theme.border
        }

        // Update indicator: download progress ring, or a badge when one is waiting.
        Rectangle {
            id: upd
            readonly property string mode: Updates.active ? "downloading" : Snapshots.staged || Updates.state === "staged" ? "staged" : Updates.state === "available" ? "available" : ""
            visible: mode !== ""
            implicitWidth: updRow.implicitWidth + 16
            implicitHeight: 28
            radius: Theme.rSm
            color: updMouse.containsMouse ? Theme.alpha(Theme.text, 0.07) : upd.mode === "staged" ? Theme.accentSoft : "transparent"
            RowLayout {
                id: updRow
                anchors.centerIn: parent
                spacing: 6
                Item {
                    implicitWidth: 18; implicitHeight: 18
                    // progress ring
                    Canvas {
                        id: ring
                        anchors.fill: parent
                        visible: upd.mode === "downloading"
                        property real v: Updates.fraction
                        property real spin: 0
                        onVChanged: requestPaint()
                        onSpinChanged: if (v < 0) requestPaint()
                        NumberAnimation on spin { running: ring.visible && ring.v < 0; from: 0; to: Math.PI * 2; duration: 1100; loops: Animation.Infinite }
                        onPaint: {
                            const c = getContext("2d");
                            c.reset();
                            c.lineWidth = 2; c.lineCap = "round";
                            c.strokeStyle = Theme.alpha(Theme.text, 0.15);
                            c.beginPath(); c.arc(9, 9, 7, 0, Math.PI * 2); c.stroke();
                            c.strokeStyle = Theme.accent;
                            c.beginPath();
                            if (v < 0) c.arc(9, 9, 7, spin, spin + 1.6);
                            else c.arc(9, 9, 7, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.03, v));
                            c.stroke();
                        }
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: upd.mode !== "downloading"
                        name: upd.mode === "staged" ? "restart_alt" : "system_update_alt"
                        size: 16; fill: 1
                        color: Theme.accent
                    }
                }
                Label {
                    text: upd.mode === "downloading" ? (Updates.fraction >= 0 ? Math.round(Updates.fraction * 100) + "%" : "Updating")
                        : upd.mode === "staged" ? "Restart to update" : "Update"
                    font.pixelSize: 12
                    color: upd.mode === "staged" ? Theme.accent : Theme.text
                    font.features: ({ "tnum": 1 })
                }
            }
            MouseArea {
                id: updMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (upd.mode === "downloading") Updates.cardHidden = !Updates.cardHidden;
                    else { Ui.closeAll(); Ui.settingsPage = "system"; Ui.settingsOpen = true; }
                }
            }
        }

        // Phase indicator: shows where the sun is and opens appearance settings.
        Rectangle {
            implicitWidth: phaseRow.implicitWidth + 16
            implicitHeight: 28
            radius: Theme.rSm
            color: phaseMouse.containsMouse ? Theme.alpha(Theme.text, 0.07) : "transparent"
            RowLayout {
                id: phaseRow
                anchors.centerIn: parent
                spacing: 6
                Icon {
                    name: Theme.isDay ? "light_mode" : "dark_mode"
                    color: Theme.accent
                    fill: 1
                    size: 16
                }
                Label {
                    text: Theme.phaseName
                    font.pixelSize: 12
                    dim: true
                    visible: phaseMouse.containsMouse || (Theme.targetDay > 0.02 && Theme.targetDay < 0.98)
                }
            }
            MouseArea {
                id: phaseMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: m => {
                    if (m.button === Qt.RightButton) Ui.togglePhase();
                    else { Ui.closeAll(); Ui.settingsPage = "appearance"; Ui.settingsOpen = true; }
                }
            }
        }

        // Status cluster opens the control center.
        Rectangle {
            implicitWidth: statusRow.implicitWidth + 18
            implicitHeight: 28
            radius: Theme.rSm
            color: Ui.controlOpen ? Theme.accentSoft : statusMouse.containsMouse ? Theme.alpha(Theme.text, 0.07) : "transparent"

            RowLayout {
                id: statusRow
                anchors.centerIn: parent
                spacing: 9
                Icon { name: Hardware.netIcon; size: 16; fill: 1 }
                Icon { name: Hardware.volumeIcon; size: 16; fill: 1; visible: Hardware.audioReady }
                RowLayout {
                    visible: Hardware.hasBattery
                    spacing: 3
                    Icon {
                        name: Hardware.batteryIcon
                        size: 16
                        fill: 1
                        rotation: 90
                        color: Hardware.batteryLevel < 0.2 && !Hardware.charging ? Theme.danger : Theme.text
                    }
                    Label {
                        visible: Settings.opts.batteryPercent
                        text: Math.round(Hardware.batteryLevel * 100) + "%"
                        font.pixelSize: 12
                        font.features: ({ "tnum": 1 })
                    }
                }
                Item {
                    implicitWidth: 16; implicitHeight: 16
                    Icon {
                        anchors.centerIn: parent
                        name: Settings.opts.doNotDisturb ? "notifications_off" : "notifications"
                        size: 16
                        fill: Notifs.count > 0 ? 1 : 0
                    }
                    Rectangle {
                        visible: Notifs.count > 0 && !Settings.opts.doNotDisturb
                        width: 7; height: 7; radius: 3.5
                        anchors { right: parent.right; top: parent.top; rightMargin: -1; topMargin: -1 }
                        color: Theme.accent
                        border.width: 1.5
                        border.color: Theme.bg
                    }
                }
            }
            MouseArea {
                id: statusMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.openOnly("controlOpen")
                onWheel: w => Hardware.setVolume(Hardware.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
            }
        }
    }
}
