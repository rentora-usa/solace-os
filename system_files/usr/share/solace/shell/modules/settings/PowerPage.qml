import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.services
import qs.widgets

// Battery, power mode, and idle timers.
ColumnLayout {
    id: page
    spacing: 12

    readonly property var bat: UPower.displayDevice
    readonly property var timeOpts: [
        { value: 60, label: "1 minute" }, { value: 120, label: "2 minutes" }, { value: 300, label: "5 minutes" },
        { value: 600, label: "10 minutes" }, { value: 900, label: "15 minutes" }, { value: 1800, label: "30 minutes" },
        { value: 3600, label: "1 hour" }, { value: 0, label: "Never" }
    ]
    function duration(s) {
        if (!s || s <= 0) return "";
        const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60);
        return h > 0 ? h + " h " + m + " min" : m + " min";
    }

    SettingHeading { eyebrow: "Power"; title: "Battery & sleep" }

    // Battery summary
    Rectangle {
        visible: Hardware.hasBattery
        Layout.fillWidth: true
        implicitHeight: 92
        radius: Theme.rMd
        color: Theme.alpha(Theme.elev2, 0.55)
        border.width: 1; border.color: Theme.borderSoft
        RowLayout {
            anchors { fill: parent; margins: 18 }
            spacing: 18
            Label { text: Math.round(Hardware.batteryLevel * 100) + "%"; role: "display"; font.pixelSize: 38; font.weight: Font.Bold }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Label {
                    text: Hardware.charging
                        ? (page.bat?.timeToFull > 0 ? "Charging · full in " + page.duration(page.bat.timeToFull) : "Charging")
                        : (page.bat?.timeToEmpty > 0 ? "On battery · about " + page.duration(page.bat.timeToEmpty) + " left" : "On battery")
                    font.weight: Font.Medium
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 8; radius: 4
                    color: Theme.elev
                    Rectangle {
                        height: parent.height; radius: 4
                        width: parent.width * Hardware.batteryLevel
                        color: Hardware.batteryLevel < 0.2 && !Hardware.charging ? Theme.danger : Theme.accent
                    }
                }
            }
        }
    }

    SettingRow {
        icon: "bolt"
        title: "Power mode"
        sub: PowerProfiles.degradationReason !== PerformanceDegradationReason.None ? "Performance is limited right now (the computer is hot, or on a lap)." : "Balanced suits most people. Power saver stretches battery life."
        Segmented {
            model: [
                { value: PowerProfile.PowerSaver, label: "Saver", icon: "eco" },
                { value: PowerProfile.Balanced, label: "Balanced", icon: "balance" }
            ].concat(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: "Performance", icon: "speed" }] : [])
            value: PowerProfiles.profile
            onPicked: v => PowerProfiles.profile = v
        }
    }

    SettingGroup {
        title: "When idle"
        SettingRow {
            inGroup: true
            icon: "lock"
            title: "Lock the screen after"
            Picker { buttonWidth: 160; model: page.timeOpts; value: Settings.opts.lockAfter; onPicked: v => Settings.opts.lockAfter = v }
        }
        SettingRow {
            inGroup: true
            icon: "monitor"
            title: "Turn off the screen after"
            Picker { buttonWidth: 160; model: page.timeOpts; value: Settings.opts.screenOffAfter; onPicked: v => Settings.opts.screenOffAfter = v }
        }
        SettingRow {
            inGroup: true
            icon: "bedtime"
            title: "Sleep after"
            sub: "Apps playing video or presenting keep the computer awake."
            Picker { buttonWidth: 160; model: page.timeOpts; value: Settings.opts.suspendAfter; onPicked: v => Settings.opts.suspendAfter = v }
        }
    }

    SettingRow {
        visible: Hardware.hasBattery
        icon: "battery_full"
        title: "Show battery percentage in the bar"
        Toggle { checked: Settings.opts.batteryPercent; onToggled: v => Settings.opts.batteryPercent = v }
    }
}
