pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Update availability and live download progress.
//   /run/solace/update.json  ← solace-update-check (timer, every 6 h)
//   /run/solace/stage.jsonl  ← solace-stage (bootc progress, JSON lines)
Singleton {
    id: root

    readonly property bool ready: true
    property string state: "none"      // none | available | staged | error
    property string version: ""
    property real checked: 0

    // Download in progress
    property bool active: false
    property real fraction: -1         // -1 = no measurement yet
    property real bytes: 0
    property real bytesTotal: 0
    property string phase: ""          // human text for what bootc is doing
    property bool cardHidden: false

    readonly property bool checking: checkProc.running

    function size(b) {
        return b >= 1e9 ? (b / 1e9).toFixed(2) + " GB" : b >= 1e6 ? Math.round(b / 1e6) + " MB" : Math.round(b / 1e3) + " KB";
    }
    function check() { checkProc.running = true; }
    function start() { cardHidden = false; Snapshots.update(); }

    Process {
        id: checkProc
        command: ["systemctl", "start", "solace-check.service"]
    }

    FileView {
        id: statusFile
        path: "/run/solace/update.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const s = JSON.parse(text());
                const was = root.state;
                root.state = s.state || "none";
                root.version = s.version || "";
                root.checked = s.checked || 0;
                if (root.state === "available" && was !== "available") root.announce();
            } catch (e) {}
        }
    }

    FileView {
        id: progressFile
        path: "/run/solace/stage.jsonl"
        watchChanges: true
        printErrors: false
        property bool seenOnce: false
        onFileChanged: reload()
        onLoaded: {
            const lines = text().split("\n").filter(l => l.trim());
            let began = false, done = null, last = null;
            for (const l of lines) {
                let ev;
                try { ev = JSON.parse(l); } catch (e) { continue; }
                if (ev.type === "SolaceBegin") { began = true; done = null; last = null; }
                else if (ev.type === "SolaceDone") done = ev;
                else if (ev.type === "ProgressBytes" || ev.type === "ProgressSteps") last = ev;
            }
            const wasActive = root.active;
            root.active = began && !done;
            if (last) {
                root.bytes = (last.bytes || 0) + (last.bytesCached || 0);
                root.bytesTotal = last.bytesTotal || 0;
                if (root.bytesTotal > 0) root.fraction = Math.min(1, root.bytes / root.bytesTotal);
                else if (last.stepsTotal > 0) root.fraction = Math.min(1, ((last.steps || 0) + (last.stepsCached || 0)) / last.stepsTotal);
                root.phase = last.task === "pulling" ? "Downloading" : last.task === "staging" || last.type === "ProgressSteps" ? "Preparing" : "Downloading";
            } else if (root.active) {
                root.fraction = -1;
                root.phase = "Checking";
            }
            // Only react to a finish we watched happen (not an old file at login).
            if (seenOnce && wasActive && done) root.finished(!!done.ok);
            seenOnce = true;
        }
    }

    signal finished(bool ok)
    onFinished: ok => {
        if (ok) notify("Update ready", "Restart to switch to the new snapshot. Your files and apps stay as they are.", [["restart", "Restart now"]]);
        else notify("Update didn't finish", "Nothing was changed. Try again from Settings → Updates.", [["settings", "Open Settings"]]);
    }

    function announce() {
        if (Settings.opts.lastAnnouncedUpdate === version) return;
        Settings.opts.lastAnnouncedUpdate = version;
        notify("Update available", (version ? "Solace " + version + " is ready to download. " : "") + "It installs in the background; you choose when to restart.",
               [["update", "Update now"], ["later", "Later"]]);
    }

    // notify-send waits for a button press and prints the chosen action.
    function notify(title, body, actions) {
        const cmd = ["notify-send", "-a", "Solace Updates", "-i", "solace-settings", "-u", "normal"];
        for (const a of actions) cmd.push("-A", a[0] + "=" + a[1]);
        cmd.push(title, body);
        const p = notifyComp.createObject(root, { command: cmd });
        p.running = true;
    }
    Component {
        id: notifyComp
        Process {
            id: np
            stdout: StdioCollector {
                onStreamFinished: {
                    const a = text.trim();
                    if (a === "update") root.start();
                    else if (a === "restart") Snapshots.reboot();
                    else if (a === "settings") { Ui.closeAll(); Ui.settingsPage = "system"; Ui.settingsOpen = true; }
                    np.destroy();
                }
            }
        }
    }
}
