pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Snapshot (bootc/ostree deployment) state, read via `rpm-ostree status --json`.
// The snapshot number is the build number at the end of the image version (14.2.215 → 215).
Singleton {
    id: root

    property var booted: null
    property var staged: null
    property var fallback: null
    property bool busy: false
    property string lastError: ""
    property string lastAction: ""   // "update" | "rollback" | "autostage" once one has finished
    readonly property string running: busy ? actionProc.what : ""   // the action in progress

    function snapNo(d) {
        if (!d || !d.version) return "–";
        const parts = String(d.version).split(".");
        return parts[parts.length - 1];
    }
    function when(d) {
        if (!d || !d.timestamp) return "";
        return Qt.formatDateTime(new Date(d.timestamp * 1000), "MMM d, h:mm ap");
    }

    function refresh() { statusProc.running = true; }

    Process {
        id: statusProc
        command: ["rpm-ostree", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const ds = JSON.parse(text).deployments || [];
                    root.booted = ds.find(d => d.booted) ?? null;
                    root.staged = ds.find(d => d.staged) ?? null;
                    root.fallback = ds.find(d => !d.booted && !d.staged) ?? null;
                } catch (e) {
                    root.lastError = "Couldn't read snapshot state";
                }
            }
        }
    }

    // Privileged actions run as system services (solace-stage, solace-rollback,
    // solace-autostage@). A polkit rule lets administrators start exactly those
    // units from the desktop, so there is no password dialog to go missing.
    signal finished(string what, bool ok)

    Process {
        id: actionProc
        property string what: ""
        onExited: (code, status) => {
            root.busy = false;
            root.lastAction = what;
            root.lastError = code === 0 ? "" : (what === "update" ? "Update failed." : what === "rollback" ? "Rollback failed. Try again, or pick the older snapshot at startup." : "Couldn't change auto-staging");
            root.lastDetail = "";
            if (code !== 0 && what === "update") reasonProc.running = true;
            root.refresh();
            root.finished(what, code === 0);
        }
    }
    // solace-stage writes the reason for a failed update as its last line
    property string lastDetail: ""
    Process {
        id: reasonProc
        command: ["cat", "/run/solace/stage.jsonl"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").reverse();
                for (const l of lines) {
                    try {
                        const ev = JSON.parse(l);
                        if (ev.type !== "SolaceDone") continue;
                        if (ev.message) root.lastError = "Update failed: " + ev.message;
                        root.lastDetail = ev.detail || "";
                        break;
                    } catch (e) {}
                }
            }
        }
    }
    function run(what, cmd) {
        if (busy) return;
        busy = true;
        actionProc.what = what;
        actionProc.command = cmd;
        actionProc.running = true;
    }
    function rollback() { run("rollback", ["systemctl", "start", "solace-rollback.service"]); }
    function update() { run("update", ["systemctl", "start", "solace-stage.service"]); }
    function setAutoStage(on) { run("autostage", ["systemctl", "start", on ? "solace-autostage@on.service" : "solace-autostage@off.service"]); }
    function reboot() { Quickshell.execDetached(["systemctl", "reboot"]); }

    Component.onCompleted: refresh()
}
