pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which Solace surfaces are open, plus the IPC entry points the keybinds call:
//   qs -p /usr/share/solace/shell ipc call <target> <function>
Singleton {
    id: root

    property bool launcherOpen: false
    property bool controlOpen: false
    property bool settingsOpen: false
    property bool rollbackOpen: false
    property bool clipboardOpen: false
    property bool storeOpen: false
    property string storeApp: ""      // app id shown in the Store's detail view
    property string storeQuery: ""    // prefilled search when opened from the launcher
    property string launcherQuery: ""  // prefilled launcher search (IPC: launcher search <text>)
    property bool locked: false
    property string settingsPage: "appearance"

    // A short on-screen message (icon is a Material Symbols name).
    signal toast(string icon, string message)

    function closeAll() {
        launcherOpen = false;
        controlOpen = false;
        settingsOpen = false;
        rollbackOpen = false;
        clipboardOpen = false;
        storeOpen = false;
    }
    function openOnly(which) {
        const was = root[which];
        closeAll();
        root[which] = !was;
    }

    function togglePhase() {
        const goingDay = !Theme.isDay;
        Settings.opts.phaseAware = false;
        Settings.opts.phaseMode = goingDay ? "day" : "night";
        toast(goingDay ? "light_mode" : "dark_mode", (goingDay ? "Day" : "Night") + " phase · auto paused");
    }
    function autoPhase() {
        Settings.opts.phaseAware = true;
        toast("routine", "Phase follows the sun again");
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.openOnly("launcherOpen"); }
        function open(): void { root.closeAll(); root.launcherOpen = true; }
        function close(): void { root.launcherOpen = false; }
        function search(text: string): void { root.launcherQuery = ""; root.launcherQuery = text; if (!root.launcherOpen) { root.closeAll(); root.launcherOpen = true; } }
    }
    IpcHandler {
        target: "control"
        function toggle(): void { root.openOnly("controlOpen"); }
    }
    IpcHandler {
        target: "settings"
        function toggle(): void { root.openOnly("settingsOpen"); }
        function open(page: string): void { root.closeAll(); root.settingsPage = page || "appearance"; root.settingsOpen = true; }
    }
    IpcHandler {
        target: "store"
        function toggle(): void { root.storeApp = ""; root.openOnly("storeOpen"); }
        function app(id: string): void { root.closeAll(); root.storeApp = id; root.storeOpen = true; }
        function search(text: string): void { root.closeAll(); root.storeApp = ""; root.storeQuery = text; root.storeOpen = true; }
    }
    IpcHandler {
        target: "wallpaper"
        function set(path: string): void { if (path) Settings.opts.wallpaper = path; }
    }
    IpcHandler {
        target: "clipboard"
        function toggle(): void { root.openOnly("clipboardOpen"); }
    }
    IpcHandler {
        target: "rollback"
        function prompt(): void { root.closeAll(); root.rollbackOpen = true; }
    }
    IpcHandler {
        target: "lock"
        function lock(): void { root.closeAll(); root.locked = true; }
    }
    IpcHandler {
        target: "phase"
        function toggle(): void { root.togglePhase(); }
        function auto(): void { root.autoPhase(); }
        function set(mode: string): void {
            Settings.opts.phaseAware = false;
            Settings.opts.phaseMode = mode === "day" ? "day" : "night";
        }
    }
    IpcHandler {
        target: "brightness"
        function up(): void { Hardware.setBrightness(Hardware.brightness + 0.05); }
        function down(): void { Hardware.setBrightness(Hardware.brightness - 0.05); }
    }
}
