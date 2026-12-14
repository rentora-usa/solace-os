pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Time zone, network time and the machine name, via systemd's timedated and
// hostnamed. A polkit rule lets administrators change them without a prompt.
Singleton {
    id: root
    property string timezone: ""
    property bool ntp: true
    property var zones: []
    property string hostname: ""
    property string lastError: ""

    function refresh() { showProc.running = true; hostProc.running = true; }
    function loadZones() { if (!zones.length) zonesProc.running = true; }

    Process {
        id: showProc
        command: ["timedatectl", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    const [k, v] = line.split("=");
                    if (k === "Timezone") root.timezone = v;
                    if (k === "NTP") root.ntp = v === "yes";
                }
            }
        }
    }
    Process {
        id: zonesProc
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: root.zones = text.trim().split("\n").filter(z => z).map(z => ({
                value: z, label: z.split("/").pop().replace(/_/g, " "), sub: z.includes("/") ? z.split("/")[0] : ""
            }))
        }
    }
    Process {
        id: hostProc
        command: ["hostnamectl", "hostname"]
        stdout: StdioCollector { onStreamFinished: root.hostname = text.trim() }
    }
    Process {
        id: setProc
        property string failMsg: ""
        stderr: StdioCollector { id: err }
        onExited: code => {
            root.lastError = code === 0 ? "" : (failMsg + (err.text.trim() ? ": " + err.text.trim() : ""));
            root.refresh();
        }
    }
    function run(cmd, failMsg) { setProc.failMsg = failMsg; setProc.command = cmd; setProc.running = true; }
    function setTimezone(z) { run(["timedatectl", "set-timezone", z], "Couldn't change the time zone"); }
    function setNtp(on) { run(["timedatectl", "set-ntp", on ? "true" : "false"], "Couldn't change automatic time"); }
    function setHostname(h) {
        const clean = String(h).trim().toLowerCase().replace(/[^a-z0-9-]/g, "-").replace(/^-+|-+$/g, "").slice(0, 63);
        if (clean) run(["hostnamectl", "set-hostname", clean], "Couldn't rename this computer");
    }
}
