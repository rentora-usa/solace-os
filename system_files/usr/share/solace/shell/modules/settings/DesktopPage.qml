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
        title: "Desktop"
        SettingRow {
            inGroup: true
            icon: "folder_special"
            title: "Files on the desktop"
            sub: "Shows what's in your Desktop folder. Drag to arrange, right-click for more."
            Toggle { checked: Settings.opts.desktopIcons; onToggled: v => Settings.opts.desktopIcons = v }
        }
        SettingRow {
            inGroup: true
            icon: "schedule"
            title: "Clock widget"
            Toggle { checked: Settings.opts.widgetClock; onToggled: v => Settings.opts.widgetClock = v }
        }
        SettingRow {
            inGroup: true
            icon: "music_note"
            title: "Now playing widget"
            sub: "Appears while music or video is playing."
            Toggle { checked: Settings.opts.widgetMedia; onToggled: v => Settings.opts.widgetMedia = v }
        }
        SettingRow {
            inGroup: true
            icon: "partly_cloudy_day"
            title: "Weather widget"
            sub: Settings.opts.weatherPlace ? "For " + Settings.opts.weatherPlace : "Choose your town below"
            Toggle { checked: Settings.opts.widgetWeather; onToggled: v => Settings.opts.widgetWeather = v }
        }
        SettingRow {
            inGroup: true
            icon: "monitoring"
            title: "System stats widget"
            sub: "Processor, memory and disk at a glance."
            Toggle { checked: Settings.opts.widgetStats; onToggled: v => Settings.opts.widgetStats = v }
        }
        SettingRow {
            inGroup: true
            icon: "calendar_month"
            title: "Calendar widget"
            Toggle { checked: Settings.opts.widgetCalendar; onToggled: v => Settings.opts.widgetCalendar = v }
        }
        SettingRow {
            inGroup: true
            icon: "sticky_note_2"
            title: "Sticky note"
            sub: "Click it on the desktop and type. It saves by itself."
            Toggle { checked: Settings.opts.widgetNotes; onToggled: v => Settings.opts.widgetNotes = v }
        }
    }

    SettingGroup {
        title: "Weather"
        visible: Settings.opts.widgetWeather
        SettingRow {
            inGroup: true
            icon: "location_on"
            title: "Town or city"
            sub: Settings.opts.weatherPlace || "Not set"
            TextBox {
                id: placeBox
                implicitWidth: 240
                icon: "search"
                placeholder: "Search for a place"
                onTextChanged: placeSearch.restart()
                Timer { id: placeSearch; interval: 450; onTriggered: Weather.search(placeBox.text) }
            }
        }
        Repeater {
            model: Weather.searchResults
            SettingRow {
                required property var modelData
                inGroup: true
                icon: "pin_drop"
                title: modelData.label
                SettingButton { text: "Use"; onClicked: { Weather.choose(modelData); placeBox.text = ""; } }
            }
        }
        SettingRow {
            inGroup: true
            icon: "thermostat"
            title: "Temperature"
            Segmented {
                model: [{ value: false, label: "°C" }, { value: true, label: "°F" }]
                value: Settings.opts.weatherFahrenheit
                onPicked: v => Settings.opts.weatherFahrenheit = v
            }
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
        title: "Workspaces"
        SettingRow {
            inGroup: true
            icon: "select_all"
            title: "Hot corner"
            sub: "Push the pointer into the top-left corner to see every window and workspace."
            Toggle { checked: Settings.opts.hotCorner; onToggled: v => Settings.opts.hotCorner = v }
        }
        SettingRow {
            inGroup: true
            icon: "view_carousel"
            title: "Getting around"
            sub: "Super+Tab shows the overview. Drag windows between workspaces there. Super+scroll or Super+1…9 switches; hover the bar's workspace dots to see what's on each."
        }
    }

    SettingGroup {
        title: "Clipboard"
        SettingRow {
            inGroup: true
            icon: "content_paste"
            title: "Clipboard history"
            sub: "Super+V shows the last 200 things you copied. Stored only on this computer."
            Toggle { checked: Settings.opts.clipboardHistory; onToggled: v => Settings.opts.clipboardHistory = v }
        }
        SettingRow {
            inGroup: true
            visible: Settings.opts.clipboardHistory
            icon: "delete_sweep"
            title: "Clear history"
            SettingButton { text: "Clear"; onClicked: { Clipboard.clear(); Ui.toast("delete_sweep", "Clipboard history cleared"); } }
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
                    ["Super+V", "Clipboard history"],
                    ["Alt+Tab", "Switch windows"],
                    ["Super+Space, then type", "Find apps, settings, files; do maths and conversions"],
                    ["Super+Shift+S", "Screenshot"],
                    ["Super+Shift+V", "Float / tile window"],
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
