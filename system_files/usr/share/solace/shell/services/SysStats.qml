pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memory and disk use for the desktop widget. Reads /proc while the widget is shown.
Singleton {
    id: root

    property int users: 0              // widgets currently showing stats
    readonly property bool active: users > 0
    property real cpu: 0               // 0..1
    property real mem: 0               // 0..1
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real disk: 0              // 0..1, home filesystem
    property string diskFree: ""
    property var cpuHistory: []        // last 40 samples
    property var prev: null

    FileView { id: stat; path: "/proc/stat"; printErrors: false }
    FileView { id: meminfo; path: "/proc/meminfo"; printErrors: false }

    Timer {
        running: root.active
        repeat: true
        triggeredOnStart: true
        interval: 2000
        onTriggered: {
            stat.reload();
            meminfo.reload();
            const line = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = line[3] + (line[4] || 0);
            const total = line.reduce((a, b) => a + b, 0);
            if (root.prev) {
                const dt = total - root.prev.total, di = idle - root.prev.idle;
                root.cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0;
                root.cpuHistory = root.cpuHistory.concat([root.cpu]).slice(-40);
            }
            root.prev = { total, idle };
            const m = {};
            for (const l of meminfo.text().split("\n")) {
                const p = l.split(/:\s+/);
                if (p.length === 2) m[p[0]] = parseInt(p[1]);
            }
            if (m.MemTotal) {
                root.memTotalGb = m.MemTotal / 1048576;
                root.memUsedGb = (m.MemTotal - (m.MemAvailable ?? m.MemFree)) / 1048576;
                root.mem = root.memUsedGb / root.memTotalGb;
            }
        }
    }
    Timer {
        running: root.active
        repeat: true
        triggeredOnStart: true
        interval: 60000
        onTriggered: df.running = true
    }
    Process {
        id: df
        command: ["df", "-B1", "--output=size,avail", Quickshell.env("HOME")]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                if (p.length === 2 && p[0] > 0) {
                    root.disk = 1 - p[1] / p[0];
                    root.diskFree = (p[1] / 1e9).toFixed(p[1] < 1e11 ? 1 : 0) + " GB free";
                }
            }
        }
    }
}
