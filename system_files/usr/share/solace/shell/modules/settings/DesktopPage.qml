import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// How the desktop behaves: motion, notifications, windows, apps, shortcuts.
ColumnLayout {
    id: page
    spacing: 12

    SettingHeading { eyebrow: "Desktop"; title: "How Solace feels" }

    SettingGroup {
        title: "Motion & notifications"
        SettingRow {
            inGroup: true
            icon: "motion_photos_off"
            title: "Reduce motion"
            sub: "Removes animations across the shell and GTK apps."
            Toggle { checked: Settings.opts.reduceMotion; onToggled: v => Settings.opts.reduceMotion = v }
        }
        SettingRow {
            inGroup: true
            icon: "do_not_disturb_on"
            title: "Do not disturb"
            sub: "Hold notification popups. Critical alerts still come through."
            Toggle { checked: Settings.opts.doNotDisturb; onToggled: v => Settings.opts.doNotDisturb = v }
        }
    }

    SettingGroup {
        title: "Windows"
        SettingRow {
            inGroup: true
            icon: "space_dashboard"
            title: "Space between windows"
            Segmented {
                model: [{ value: 0, label: "None" }, { value: 8, label: "Tight" }, { value: 14, label: "Default" }, { value: 24, label: "Airy" }]
                value: Settings.opts.gaps
                onPicked: v => Settings.opts.gaps = v
            }
        }
    }

    SettingGroup {
        title: "Apps"
        SettingRow {
            inGroup: true
            icon: "inventory_2"
            title: "Sandbox new apps by default"
            sub: "`solace install` uses isolated Flatpak sandboxes. Turn off to layer system packages instead."
            Toggle { checked: Settings.opts.sandboxApps; onToggled: v => Settings.opts.sandboxApps = v }
        }
    }

    SettingGroup {
        title: "Keyboard shortcuts"
        GridLayout {
            Layout.fillWidth: true
            Layout.margins: 16
            columns: 2
            columnSpacing: 24
            rowSpacing: 9
            Repeater {
                model: [
                    ["Super+Space", "Launcher: apps, files, maths, commands"],
                    ["Super+Enter", "Terminal"],
                    ["Super+E", "Files"],
                    ["Super+,", "Settings"],
                    ["Super+N", "Notifications & controls"],
                    ["Super+L", "Lock"],
                    ["Super+P", "Toggle day / night"],
                    ["Super+Q", "Close window"],
                    ["Super+F", "Maximise column"],
                    ["Super+Shift+F", "Full screen"],
                    ["Super+←/→", "Move focus between columns"],
                    ["Super+Shift+←/→", "Move window"],
                    ["Super+1…9", "Go to workspace"],
                    ["Super+Tab", "Overview of all windows"],
                    ["Print", "Screenshot (Ctrl: screen, Alt: window)"],
                    ["Super+Shift+R", "Roll back the last update"],
                    ["Super+Shift+/", "Every shortcut"]
                ]
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 12
                    Rectangle {
                        implicitWidth: Math.max(118, keyLabel.implicitWidth + 16)
                        implicitHeight: 24
                        radius: 6
                        color: Theme.elev
                        border.width: 1; border.color: Theme.border
                        Label { id: keyLabel; anchors.centerIn: parent; text: parent.parent.modelData[0]; role: "mono"; font.pixelSize: 11 }
                    }
                    Label { Layout.fillWidth: true; text: parent.modelData[1]; dim: true; font.pixelSize: 12 }
                }
            }
        }
    }
}
