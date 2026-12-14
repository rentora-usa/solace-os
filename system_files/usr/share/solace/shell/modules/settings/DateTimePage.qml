import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    spacing: 12
    Component.onCompleted: { DateTime.refresh(); DateTime.loadZones(); }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    SettingHeading { eyebrow: "Date & time"; title: "Clock" }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 110
        radius: Theme.rMd
        color: Theme.alpha(Theme.elev2, 0.55)
        border.width: 1; border.color: Theme.borderSoft
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 2
            Label { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDateTime(clock.date, Settings.opts.clock24 ? "HH:mm:ss" : "h:mm:ss ap"); role: "display"; font.pixelSize: 40; font.weight: Font.Bold; font.features: ({ "tnum": 1 }) }
            Label { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDateTime(clock.date, "dddd, MMMM d, yyyy") + (DateTime.timezone ? "  ·  " + DateTime.timezone.replace(/_/g, " ") : ""); dim: true }
        }
    }

    Label { visible: DateTime.lastError.length > 0; text: DateTime.lastError; color: Theme.danger; Layout.fillWidth: true; wrapMode: Text.Wrap }

    SettingGroup {
        SettingRow {
            inGroup: true
            icon: "sync"
            title: "Set time automatically"
            sub: "Keeps the clock exact using internet time servers."
            Toggle { checked: DateTime.ntp; onToggled: v => DateTime.setNtp(v) }
        }
        SettingRow {
            inGroup: true
            icon: "public"
            title: "Time zone"
            Picker {
                buttonWidth: 260
                searchable: true
                placeholder: DateTime.timezone || "Choose…"
                model: DateTime.zones
                value: DateTime.timezone
                onPicked: v => DateTime.setTimezone(v)
            }
        }
        SettingRow {
            inGroup: true
            icon: "schedule"
            title: "24-hour clock"
            Toggle {
                checked: Settings.opts.clock24
                onToggled: v => {
                    Settings.opts.clock24 = v;
                    Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "clock-format", v ? "24h" : "12h"]);
                }
            }
        }
    }
}
