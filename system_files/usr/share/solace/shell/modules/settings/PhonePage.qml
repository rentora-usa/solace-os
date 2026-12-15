import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Phone link (KDE Connect).
ColumnLayout {
    id: page
    spacing: 12
    Component.onCompleted: Phone.refresh()

    SettingHeading {
        eyebrow: "Phone"
        title: "Phone link"
        intro: "See your phone's notifications here, send files and links both ways, and ring it when it's lost. Install the free KDE Connect app on your phone and keep both on the same Wi-Fi."
    }

    SettingGroup {
        SettingRow {
            inGroup: true
            icon: "smartphone"
            title: "Phone link"
            sub: Settings.opts.phoneLink ? "Looking for phones on your network" : "Off"
            Toggle { checked: Settings.opts.phoneLink; onToggled: v => Settings.opts.phoneLink = v }
        }
    }

    SettingGroup {
        visible: Settings.opts.phoneLink
        title: "Phones"
        Label {
            visible: Phone.devices.length === 0
            Layout.fillWidth: true
            Layout.margins: 16
            wrapMode: Text.Wrap
            dim: true
            text: Phone.cliMissing ? "KDE Connect isn't installed on this system."
                : "No phones yet. Open KDE Connect on your phone; it appears here within a few seconds."
        }
        Repeater {
            model: Phone.devices
            ColumnLayout {
                id: dev
                required property var modelData
                Layout.fillWidth: true
                spacing: 0
                SettingRow {
                    inGroup: true
                    icon: dev.modelData.reachable ? "smartphone" : "phonelink_off"
                    title: dev.modelData.name
                    sub: dev.modelData.paired ? (dev.modelData.reachable ? "Connected" : "Paired · not nearby") : "Not paired yet"
                    RowLayout {
                        spacing: 6
                        SettingButton { visible: !dev.modelData.paired; text: "Pair"; icon: "link"; primary: true; onClicked: Phone.pair(dev.modelData.id) }
                        SettingButton { visible: dev.modelData.paired; text: "Unpair"; danger: true; onClicked: Phone.unpair(dev.modelData.id) }
                    }
                }
                Flow {
                    visible: dev.modelData.paired && dev.modelData.reachable
                    Layout.fillWidth: true
                    Layout.leftMargin: 56
                    Layout.bottomMargin: 12
                    spacing: 8
                    SettingButton { text: "Ring"; icon: "ring_volume"; onClicked: Phone.ring(dev.modelData.id) }
                    SettingButton { text: "Send files…"; icon: "upload_file"; onClicked: { Ui.settingsOpen = false; Phone.sendFiles(dev.modelData.id); } }
                    SettingButton { text: "Send clipboard"; icon: "content_paste_go"; onClicked: Phone.sendClipboard(dev.modelData.id) }
                    SettingButton { text: "Ping"; icon: "notifications_active"; onClicked: Phone.ping(dev.modelData.id) }
                    SettingButton { text: "More…"; icon: "open_in_new"; onClicked: { Ui.settingsOpen = false; Phone.browse(dev.modelData.id); } }
                }
            }
        }
        SettingRow {
            inGroup: true
            icon: "info"
            title: "Pairing"
            sub: "After you press Pair, accept the request on your phone. Notifications, clipboard sync and file sharing can be chosen in the phone app."
        }
    }
}
