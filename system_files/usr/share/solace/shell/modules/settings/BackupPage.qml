import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.widgets

// Backups of your home folder to an external drive. Snapshots protect the
// system; this protects your files.
ColumnLayout {
    id: page
    spacing: 12

    readonly property string helper: "/usr/libexec/solace-backup"
    property var drives: []
    property var snapshots: []
    property var last: null           // last result: { ok, dest, message, at }
    property bool running: false
    property real fraction: 0
    property string progressText: ""
    readonly property string dest: Settings.opts.backupDest
    readonly property bool destHere: drives.some(d => d.path === dest)

    Component.onCompleted: { drivesProc.running = true; listProc.running = true; }
    Timer { interval: 4000; repeat: true; running: true; onTriggered: drivesProc.running = true }

    Process {
        id: drivesProc
        command: [page.helper, "drives"]
        stdout: StdioCollector { onStreamFinished: { try { page.drives = JSON.parse(text); } catch (e) { page.drives = []; } } }
    }
    Process {
        id: listProc
        command: [page.helper, "list", page.dest]
        stdout: StdioCollector { onStreamFinished: { try { page.snapshots = JSON.parse(text); } catch (e) { page.snapshots = []; } } }
    }
    onDestChanged: listProc.running = true
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/solace/backup.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { page.last = JSON.parse(text()); } catch (e) {} }
    }
    Process {
        id: runProc
        command: [page.helper, "run", page.dest]
        stdout: SplitParser {
            onRead: line => {
                let m; try { m = JSON.parse(line); } catch (e) { return; }
                if (m.type === "progress") { page.fraction = m.fraction; page.progressText = m.text; }
                else if (m.type === "done") Ui.toast(m.ok ? "backup" : "error", m.ok ? "Backup finished" : (m.error || "Backup failed"));
            }
        }
        onRunningChanged: page.running = running
        onExited: listProc.running = true
    }
    function backUp() { fraction = 0; progressText = "Starting…"; runProc.running = true; }
    function ago(iso) {
        if (!iso) return "never";
        const s = (Date.now() - new Date(iso).getTime()) / 1000;
        if (s < 90) return "just now";
        if (s < 3600) return Math.round(s / 60) + " minutes ago";
        if (s < 86400) return Math.round(s / 3600) + " hours ago";
        return Math.round(s / 86400) + " days ago";
    }
    function gb(b) { return (b / 1e9).toFixed(b < 1e11 ? 1 : 0) + " GB"; }
    function nice(name) {   // 2026-12-15_093012 → Dec 15, 2026 · 09:30
        const m = name.match(/^(\d+)-(\d+)-(\d+)_(\d\d)(\d\d)/);
        return m ? Qt.formatDateTime(new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5]), "MMM d, yyyy · hh:mm") : name;
    }

    SettingHeading {
        eyebrow: "Backup"
        title: "Keep a copy of your files"
        intro: "Plug in an external drive and choose it below. Solace copies your home folder to it once a day while it's connected; each backup only adds what changed."
    }

    // status card
    Surface {
        shadow: false
        level: 2
        Layout.fillWidth: true
        implicitHeight: statusCol.implicitHeight + 32
        ColumnLayout {
            id: statusCol
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 16 }
            spacing: 10
            RowLayout {
                spacing: 14
                Rectangle {
                    implicitWidth: 44; implicitHeight: 44; radius: 12
                    color: page.last?.ok === false ? Theme.alpha(Theme.danger, 0.15) : Theme.accentSoft
                    Icon { anchors.centerIn: parent; name: page.last?.ok === false ? "error" : page.dest ? "backup" : "hard_drive"; size: 24; fill: 1; color: page.last?.ok === false ? Theme.danger : Theme.accent }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Label {
                        role: "display"; font.pixelSize: 17
                        text: page.running ? "Backing up…"
                            : !page.dest ? "No backup drive chosen"
                            : page.last?.ok === false ? "The last backup didn't finish"
                            : page.last?.ok ? "Last backup " + page.ago(page.last.at)
                            : "No backups yet"
                    }
                    Label {
                        Layout.fillWidth: true; wrapMode: Text.Wrap; dim: true
                        text: page.running ? page.progressText
                            : !page.dest ? "Choose a drive below to start."
                            : page.last?.ok === false ? page.last.message
                            : page.destHere ? "To " + page.dest.split("/").pop() + " · connected"
                            : "To " + page.dest.split("/").pop() + " · plug it in to back up"
                    }
                }
                SettingButton {
                    visible: !!page.dest && !page.running
                    enabled_: page.destHere
                    text: "Back up now"; icon: "backup"; primary: true
                    onClicked: page.backUp()
                }
            }
            ProgressLine { visible: page.running; Layout.fillWidth: true; value: page.fraction > 0 ? page.fraction : -1 }
        }
    }

    SettingGroup {
        title: "Backup drive"
        Label {
            visible: page.drives.length === 0
            Layout.fillWidth: true
            Layout.margins: 16
            wrapMode: Text.Wrap
            dim: true
            text: "No external drives connected. Plug one in (open it once in Files if it doesn't appear)."
        }
        Repeater {
            model: page.drives
            SettingRow {
                required property var modelData
                inGroup: true
                icon: "hard_drive"
                title: modelData.label + (modelData.path === page.dest ? "  ·  backup drive" : "")
                sub: page.gb(modelData.avail) + " free of " + page.gb(modelData.size) + " · " + modelData.fstype
                     + (/vfat|exfat/.test(modelData.fstype) ? " · works, but each backup is a full copy" : "")
                SettingButton {
                    visible: modelData.path !== page.dest
                    text: "Use this drive"
                    onClicked: Settings.opts.backupDest = modelData.path
                }
            }
        }
        SettingRow {
            inGroup: true
            icon: "event_repeat"
            title: "Back up automatically"
            sub: "Once a day while the drive is connected."
            Toggle { checked: Settings.opts.backupAuto; onToggled: v => Settings.opts.backupAuto = v }
        }
    }

    SettingGroup {
        title: "Restore"
        visible: !!page.dest
        Label {
            visible: page.snapshots.length === 0
            Layout.fillWidth: true
            Layout.margins: 16
            dim: true
            text: page.destHere ? "No backups on this drive yet." : "Connect the backup drive to see its backups."
        }
        Repeater {
            model: page.snapshots.slice(0, 8)
            SettingRow {
                required property var modelData
                required property int index
                inGroup: true
                icon: index === 0 ? "history_toggle_off" : "history"
                title: page.nice(modelData.name) + (index === 0 ? "  ·  latest" : "")
                sub: "Open it, then copy back whatever you need."
                SettingButton { text: "Browse"; icon: "folder_open"; onClicked: { Ui.settingsOpen = false; Quickshell.execDetached(["nautilus", modelData.path]); } }
            }
        }
    }
}
