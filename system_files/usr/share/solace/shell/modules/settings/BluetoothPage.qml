import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.widgets

// Bluetooth through BlueZ: pair, connect, forget, battery levels.
ColumnLayout {
    id: page
    spacing: 12

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var all: adapter ? adapter.devices.values : []
    readonly property var mine: all.filter(d => d.paired || d.bonded).sort((a, b) => b.connected - a.connected)
    readonly property var nearby: all.filter(d => !d.paired && !d.bonded && (d.name || d.deviceName))

    Component.onCompleted: if (adapter && adapter.enabled) adapter.discovering = true
    Component.onDestruction: if (adapter) adapter.discovering = false

    function iconFor(d) {
        const i = d.icon || "";
        return i.includes("headset") || i.includes("headphone") ? "headphones"
             : i.includes("audio") ? "speaker"
             : i.includes("keyboard") ? "keyboard"
             : i.includes("mouse") ? "mouse"
             : i.includes("phone") ? "smartphone"
             : i.includes("computer") ? "computer"
             : i.includes("gaming") || i.includes("joystick") ? "sports_esports"
             : "bluetooth";
    }
    function nameOf(d) { return d.name || d.deviceName || d.address; }

    SettingHeading { eyebrow: "Bluetooth"; title: "Devices" }

    SettingRow {
        icon: "bluetooth"
        title: "Bluetooth"
        sub: !page.adapter ? "No Bluetooth adapter found" : page.adapter.enabled ? "Visible to nearby devices as “" + page.adapter.name + "” while this page is open" : ""
        Toggle {
            visible: !!page.adapter
            checked: page.adapter?.enabled ?? false
            onToggled: v => { page.adapter.enabled = v; if (v) page.adapter.discovering = true; }
        }
    }

    SettingGroup {
        visible: !!page.adapter && page.adapter.enabled && page.mine.length > 0
        title: "My devices"
        Repeater {
            model: page.mine
            SettingRow {
                required property var modelData
                inGroup: true
                icon: page.iconFor(modelData)
                title: page.nameOf(modelData)
                sub: (modelData.connected ? "Connected" : "Not connected")
                   + (modelData.batteryAvailable ? " · battery " + Math.round(modelData.battery * 100) + "%" : "")
                SettingButton { text: "Forget"; onClicked: modelData.forget() }
                SettingButton {
                    text: modelData.connected ? "Disconnect" : "Connect"
                    primary: !modelData.connected
                    onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                }
            }
        }
    }

    SettingGroup {
        visible: !!page.adapter && page.adapter.enabled
        title: page.adapter?.discovering ? "Nearby · searching…" : "Nearby"
        Repeater {
            model: page.nearby
            SettingRow {
                required property var modelData
                inGroup: true
                icon: page.iconFor(modelData)
                title: page.nameOf(modelData)
                sub: modelData.pairing ? "Pairing… confirm on the device if it asks" : ""
                SettingButton {
                    text: modelData.pairing ? "Cancel" : "Pair"
                    primary: !modelData.pairing
                    onClicked: {
                        if (modelData.pairing) { modelData.cancelPair(); return; }
                        modelData.trusted = true;
                        modelData.pair();
                    }
                }
            }
        }
        SettingRow {
            inGroup: true
            visible: page.nearby.length === 0
            icon: "radar"
            title: "Looking for devices"
            sub: "Put your device in pairing mode. It will show up here."
        }
    }
}
