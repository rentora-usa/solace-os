pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// (Named Hardware, not Status: Quickshell.Services.SystemTray exports a `Status` type
// that would shadow it in any file importing the tray.)
// Hardware state for the bar and control center: audio, battery, network, brightness.
Singleton {
    id: root

    // ------------------------------------------------------------ audio
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool audioReady: sink?.audio ? true : false
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    function setVolume(v) {
        if (!sink?.audio) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted; }
    readonly property string volumeIcon: muted || volume <= 0.001 ? "volume_off" : volume < 0.34 ? "volume_mute" : volume < 0.67 ? "volume_down" : "volume_up"

    // ------------------------------------------------------------ battery
    readonly property var battery: UPower.displayDevice
    // VMs often expose a "battery" that never reports a level: only show a real one.
    readonly property bool hasBattery: (battery?.isLaptopBattery ?? false) && (battery?.ready ?? false) && Number.isFinite(battery?.percentage)
    readonly property real batteryLevel: {
        const p = battery?.percentage ?? 0;
        if (!Number.isFinite(p)) return 0;
        return p > 1 ? p / 100 : p;
    }
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging || battery?.state === UPowerDeviceState.FullyCharged
    readonly property string batteryIcon: {
        if (charging) return "battery_charging_full";
        const steps = ["battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar", "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_full"];
        return steps[Math.min(7, Math.floor(batteryLevel * 8))];
    }

    // ------------------------------------------------------------ network (NetworkManager via nmcli)
    property string netType: "none"     // wifi | ethernet | none
    property string netName: ""
    property int wifiSignal: 0
    property bool wifiEnabled: true
    readonly property string netIcon: {
        if (netType === "ethernet") return "lan";
        if (netType !== "wifi") return wifiEnabled ? "wifi_off" : "signal_wifi_off";
        return wifiSignal > 70 ? "network_wifi" : wifiSignal > 40 ? "network_wifi_3_bar" : wifiSignal > 15 ? "network_wifi_2_bar" : "network_wifi_1_bar";
    }

    Process {
        id: devProc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                let type = "none", name = "";
                for (const line of text.trim().split("\n")) {
                    const [t, state, ...conn] = line.split(":");
                    if (state !== "connected") continue;
                    if (t === "ethernet" && type !== "ethernet") { type = "ethernet"; name = conn.join(":"); }
                    else if (t === "wifi" && type === "none") { type = "wifi"; name = conn.join(":"); }
                }
                root.netType = type;
                root.netName = name;
            }
        }
    }
    Process {
        id: sigProc
        command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL", "device", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector {
            onStreamFinished: {
                const cur = text.split("\n").find(l => l.startsWith("*"));
                root.wifiSignal = cur ? parseInt(cur.split(":")[1]) || 0 : 0;
            }
        }
    }
    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector { onStreamFinished: root.wifiEnabled = text.trim() === "enabled" }
    }
    function refreshNetwork() {
        devProc.running = true;
        sigProc.running = true;
        radioProc.running = true;
    }
    function setWifi(on) {
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
        wifiEnabled = on;
        netRefreshSoon.restart();
    }
    Timer { interval: 6000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refreshNetwork() }
    Timer { id: netRefreshSoon; interval: 1200; onTriggered: root.refreshNetwork() }

    // ------------------------------------------------------------ brightness (brightnessctl)
    property real brightness: -1  // -1 = no backlight (desktop monitor)
    readonly property bool hasBacklight: brightness >= 0
    Process {
        id: briProc
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",");
                root.brightness = f.length >= 5 ? parseInt(f[2]) / parseInt(f[4]) : -1;
            }
        }
    }
    function setBrightness(v) {
        if (!hasBacklight) return;
        brightness = Math.max(0.02, Math.min(1, v));
        Quickshell.execDetached(["brightnessctl", "-c", "backlight", "set", Math.round(brightness * 100) + "%"]);
        Ui.toast("light_mode", "Brightness " + Math.round(brightness * 100) + "%");
    }
    Component.onCompleted: briProc.running = true
}
