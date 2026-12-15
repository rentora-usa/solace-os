pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The Solace Store's data: the Flathub catalog, what's installed, what has
// updates, and the install/remove/update queue. The work happens in
// /usr/libexec/solace-store, which reports progress as JSON lines.
Singleton {
    id: root

    readonly property string helper: "/usr/libexec/solace-store"
    readonly property bool ready: true
    property var apps: []            // catalog
    property var byId: ({})
    property var installed: ({})     // id -> { name, version, size }
    property var updates: []         // [{ id, name, version }]
    property bool loading: false
    property bool failed: false
    property bool loadedOnce: false

    // queue: [{ id, kind: install|remove|update }]; the first entry is running
    property var queue: []
    property string activeId: ""
    property string activeKind: ""
    property real fraction: 0
    property string status: ""
    readonly property bool busy: activeKind.length > 0

    // Hand-picked apps for the Discover page (shown when they exist in the catalog).
    readonly property var picks: [
        "org.libreoffice.LibreOffice", "org.gimp.GIMP", "org.videolan.VLC", "com.spotify.Client",
        "com.discordapp.Discord", "com.valvesoftware.Steam", "com.obsproject.Studio", "org.blender.Blender",
        "org.kde.krita", "org.inkscape.Inkscape", "org.mozilla.Thunderbird", "md.obsidian.Obsidian",
        "com.visualstudio.code", "org.telegram.desktop", "org.signal.Signal", "com.usebottles.bottles",
        "io.github.flattool.Warehouse", "com.github.tchx84.Flatseal", "org.gnome.Boxes", "com.heroicgameslauncher.hgl"
    ]
    readonly property var categories: [
        { id: "office", label: "Productivity", icon: "work", match: ["Office"] },
        { id: "graphics", label: "Graphics & photo", icon: "brush", match: ["Graphics"] },
        { id: "media", label: "Audio & video", icon: "music_note", match: ["AudioVideo", "Audio", "Video"] },
        { id: "games", label: "Games", icon: "sports_esports", match: ["Game"] },
        { id: "social", label: "Communication", icon: "forum", match: ["Network", "Chat", "InstantMessaging", "Email"] },
        { id: "dev", label: "Developer tools", icon: "code", match: ["Development"] },
        { id: "learn", label: "Education & science", icon: "school", match: ["Education", "Science"] },
        { id: "utils", label: "Utilities", icon: "handyman", match: ["Utility", "System"] }
    ]

    signal finished(string id, string kind, bool ok, string error)

    // Docks saved before the Store existed get it pinned once, next to Settings.
    Connections {
        target: Settings
        function onLoadedChanged() { root.pinOnce(); }
    }
    Component.onCompleted: pinOnce()
    function pinOnce() {
        {
            if (!Settings.loaded || Settings.opts.storePinned) return;
            const p = Array.from(Settings.opts.pinned).filter(x => x !== "solace-store");
            const at = p.indexOf("solace-settings");
            p.splice(at < 0 ? p.length : at, 0, "solace-store");
            Settings.opts.pinned = p;
            Settings.opts.storePinned = true;
        }
    }

    function load(refresh) {
        if (loading) return;
        loading = true;
        failed = false;
        catalogProc.command = [helper, "catalog"].concat(refresh ? ["--refresh"] : []);
        catalogProc.running = true;
        refreshInstalled();
    }
    function refreshInstalled() {
        installedProc.running = true;
    }
    function checkUpdates() {
        updatesProc.running = true;
    }

    function inCategory(app, cat) {
        return app.categories.some(c => cat.match.includes(c));
    }
    function search(text) {
        const q = text.trim().toLowerCase();
        if (!q) return [];
        const scored = [];
        for (const a of apps) {
            const n = a.name.toLowerCase();
            let s = n === q ? 100 : n.startsWith(q) ? 60 : n.includes(q) ? 40
                  : a.keywords.toLowerCase().includes(q) ? 20
                  : a.summary.toLowerCase().includes(q) ? 12 : a.id.toLowerCase().includes(q) ? 8 : 0;
            if (!s) continue;
            if (a.verified) s += 3;
            if (picks.includes(a.id)) s += 5;
            scored.push({ a, s });
        }
        scored.sort((x, y) => y.s - x.s || x.a.name.localeCompare(y.a.name));
        return scored.slice(0, 60).map(x => x.a);
    }
    function isInstalled(id) { return installed[id] !== undefined; }
    function hasUpdate(id) { return updates.some(u => u.id === id); }
    function queued(id) { return queue.find(q => q.id === id)?.kind ?? ""; }
    function size(bytes) {
        if (!bytes) return "";
        const u = ["B", "KB", "MB", "GB"];
        let i = 0, v = bytes;
        while (v >= 1000 && i < u.length - 1) { v /= 1000; i++; }
        return v.toFixed(v < 10 && i > 1 ? 1 : 0) + " " + u[i];
    }
    function launch(id) {
        Quickshell.execDetached(["flatpak", "run", id]);
    }

    function enqueue(id, kind) {
        if (queue.some(q => q.id === id && q.kind === kind)) return;
        queue = queue.concat([{ id, kind }]);
        next();
    }
    function install(id) { enqueue(id, "install"); }
    function remove(id) { enqueue(id, "remove"); }
    function update(id) { enqueue(id, "update"); }
    function updateAll() { for (const u of updates) enqueue(u.id, "update"); }

    function next() {
        if (busy || queue.length === 0) return;
        const job = queue[0];
        activeId = job.id;
        activeKind = job.kind;
        fraction = 0;
        status = "Starting…";
        lastError = "";
        work.command = [helper, job.kind, job.id];
        work.running = true;
    }
    property string lastError: ""

    Process {
        id: work
        stdout: SplitParser {
            onRead: line => {
                let m;
                try { m = JSON.parse(line); } catch (e) { return; }
                if (m.type === "progress") {
                    root.fraction = m.fraction;
                    root.status = m.status;
                } else if (m.type === "done" && !m.ok) {
                    root.lastError = m.error || "Something went wrong";
                }
            }
        }
        stderr: StdioCollector { id: workErr }
        onExited: code => {
            const id = root.activeId, kind = root.activeKind;
            const ok = code === 0;
            const err = root.lastError || (ok ? "" : (workErr.text.trim().split("\n").pop() || "Something went wrong"));
            root.queue = root.queue.slice(1);
            root.activeId = "";
            root.activeKind = "";
            root.refreshInstalled();
            if (kind === "update") root.checkUpdates();
            root.finished(id, kind, ok, err);
            const name = root.byId[id]?.name ?? root.installed[id]?.name ?? id;
            Quickshell.execDetached(["notify-send", "-a", "Solace Store", "-i", root.byId[id]?.icon || "system-software-install",
                ok ? ({ install: name + " is installed", remove: name + " was removed", update: name + " is up to date" })[kind]
                   : "Couldn't " + kind + " " + name,
                ok ? (kind === "install" ? "Find it in the launcher." : "") : err]);
            root.next();
        }
    }

    Process {
        id: catalogProc
        stdout: StdioCollector { id: catalogOut }
        onExited: code => {
            const path = catalogOut.text.trim().split("\n").pop();
            if (code !== 0 || !path) {
                root.loading = false;
                root.failed = true;
                return;
            }
            catalogFile.path = "";
            catalogFile.path = path;
        }
    }
    FileView {
        id: catalogFile
        blockLoading: false
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text());
                const map = {};
                for (const a of data.apps) map[a.id] = a;
                root.byId = map;
                root.apps = data.apps;
            } catch (e) {
                root.failed = true;
            }
            root.loading = false;
            root.loadedOnce = true;
        }
        onLoadFailed: { root.loading = false; root.failed = true; }
    }

    Process {
        id: installedProc
        command: [root.helper, "installed"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const map = {};
                    for (const a of JSON.parse(text)) map[a.id] = a;
                    root.installed = map;
                } catch (e) {}
            }
        }
    }
    Process {
        id: updatesProc
        command: [root.helper, "updates"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.updates = JSON.parse(text); } catch (e) { root.updates = []; } }
        }
    }
    // Look for app updates a few minutes after login, then twice a day.
    Timer { running: true; interval: 4 * 60 * 1000; onTriggered: { root.checkUpdates(); interval = 12 * 3600 * 1000; restart(); } }
}
