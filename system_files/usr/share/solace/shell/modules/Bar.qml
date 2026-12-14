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

        // Workspaces on this output: pills that widen when active.
        Rectangle {
            implicitWidth: wsRow.implicitWidth + 12
            implicitHeight: 24
            radius: 12
            color: Theme.alpha(Theme.text, 0.05)
            border.width: 1
            border.color: Theme.borderSoft

            Row {
                id: wsRow
                anchors.centerIn: parent
                spacing: 5
                Repeater {
                    model: Niri.workspacesOn(bar.modelData.name)
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool occupied: Niri.windowsOnWorkspace(modelData.id).length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        height: 8
                        width: modelData.is_active ? 26 : 8
                        radius: 4
                        color: modelData.is_active ? Theme.accent : occupied ? Theme.dim : Theme.alpha(Theme.dim, 0.35)
                        Behavior on width { NumberAnimation { duration: Theme.motion(220); easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: Theme.motion(220) } }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Niri.focusWorkspace(parent.modelData.idx)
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
