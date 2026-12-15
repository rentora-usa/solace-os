pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Phone link through KDE Connect: pair an Android phone (or iPhone with the
// KDE Connect app), get its notifications, send files and links, ring it.
// The daemon starts on demand over D-Bus; this only runs while Phone link is on.
Singleton {
    id: root
    readonly property bool ready: true
    readonly property bool enabled: Settings.opts.phoneLink
    readonly property bool available: true
    property var devices: []      // [{ id, name, paired, reachable }]
    property bool cliMissing: false

    function refresh() { if (enabled) list.running = true; }
    function cli(args) { Quickshell.execDetached(["kdeconnect-cli"].concat(args)); again.restart(); }
    function pair(id) { cli(["-d", id, "--pair"]); }
    function unpair(id) { cli(["-d", id, "--unpair"]); }
    function ring(id) { cli(["-d", id, "--ring"]); }
    function ping(id) { cli(["-d", id, "--ping-msg", "Hello from Solace"]); }
    function sendClipboard(id) { Quickshell.execDetached(["sh", "-c", "kdeconnect-cli -d \"$1\" --share-text \"$(wl-paste --no-newline)\"", "sh", id]); }
    function sendFiles(id) {
        Quickshell.execDetached(["sh", "-c", "f=$(zenity --file-selection --multiple --separator='\n' --title='Send to phone') && printf '%s\n' \"$f\" | while read -r p; do kdeconnect-cli -d \"$1\" --share \"$p\"; done", "sh", id]);
    }
    function browse(id) { Quickshell.execDetached(["kdeconnect-app"]); }

    onEnabledChanged: {
        if (enabled) { refresh(); }
        else { devices = []; Quickshell.execDetached(["pkill", "-x", "kdeconnectd"]); }
    }
    Component.onCompleted: refresh()
    Timer { running: root.enabled; repeat: true; interval: 6000; onTriggered: root.refresh() }
    Timer { id: again; interval: 1500; onTriggered: root.refresh() }

    Process {
        id: list
        // "- Pixel 8: 1a2b3c (paired and reachable)"
        command: ["sh", "-c", "kdeconnect-cli --refresh >/dev/null 2>&1; kdeconnect-cli -l 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const l of text.split("\n")) {
                    const m = l.match(/^-\s+(.+):\s+(\S+)\s+\((.*)\)\s*$/);
                    if (m) out.push({ name: m[1], id: m[2], paired: /paired/.test(m[3]) && !/not paired/.test(m[3]), reachable: /reachable/.test(m[3]) && !/unreachable/.test(m[3]) });
                }
                root.devices = out;
            }
        }
        onExited: code => root.cliMissing = code === 127
    }
}
