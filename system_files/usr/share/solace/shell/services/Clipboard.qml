pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history via cliphist. The shell runs the watcher itself, so the
// Settings toggle turns history on and off immediately.
Singleton {
    id: root
    property var entries: []      // [{ id, text, image }]
    readonly property bool ready: true
    readonly property bool enabled: Settings.opts.clipboardHistory

    Process {
        id: watcher
        running: root.enabled
        command: ["wl-paste", "--watch", "cliphist", "-max-items", "200", "store"]
        onExited: if (root.enabled) again.start()
    }
    Timer { id: again; interval: 3000; onTriggered: watcher.running = root.enabled }

    function refresh() { listProc.running = true; }
    Process {
        id: listProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l).slice(0, 100).map(l => {
                    const tab = l.indexOf("\t");
                    const id = l.slice(0, tab), body = l.slice(tab + 1);
                    const img = body.match(/^\[\[ binary data .*?(png|jpeg|jpg|webp|gif|bmp).*?(\d+x\d+)? ?\]\]$/i);
                    return { id: id, line: l, text: body, image: !!img, dims: img ? (body.match(/(\d+x\d+)/) || [, ""])[1] : "" };
                });
            }
        }
    }
    // Put an entry back on the clipboard.
    function use(e) {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", e.line]);
    }
    function remove(e) {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist delete", "sh", e.line]);
        entries = entries.filter(x => x.id !== e.id);
    }
    function clear() { Quickshell.execDetached(["cliphist", "wipe"]); entries = []; }

    // For image previews: decode one entry to a temp file.
    function previewPath(e) { return "/tmp/solace-clip-" + Quickshell.env("USER") + "-" + e.id + ".png"; }
    function decodeImage(e) {
        Quickshell.execDetached(["sh", "-c", "[ -s \"$2\" ] || printf '%s' \"$1\" | cliphist decode > \"$2\"", "sh", e.line, previewPath(e)]);
    }
}
