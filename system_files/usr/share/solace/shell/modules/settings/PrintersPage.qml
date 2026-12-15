import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.widgets

// Printers and scanners. Network printers that support driverless printing
// (almost all made since 2015) appear by themselves; others are added with
// the printer setup tool.
ColumnLayout {
    id: page
    spacing: 12

    property var printers: []     // [{ name, label, state, isDefault }]
    property bool loaded: false
    property bool cupsDown: false

    function refresh() { list.running = true; }
    Component.onCompleted: refresh()
    Timer { interval: 5000; repeat: true; running: true; onTriggered: page.refresh() }

    Process {
        id: list
        // destinations (incl. discovered), the default, and the state of each
        command: ["sh", "-c", "lpstat -e 2>/dev/null; echo '@@'; lpstat -d 2>/dev/null; echo '@@'; lpstat -p 2>/dev/null; echo '@@'; lpstat -r 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [dests, def, states, sched] = text.split("@@\n").concat(["", "", "", ""]);
                page.cupsDown = !/scheduler is running/.test(sched);
                const defName = (def.match(/system default destination: (\S+)/) || [])[1] || "";
                const st = {};
                for (const l of states.split("\n")) {
                    const m = l.match(/^printer (\S+) (?:is )?(\w+)/);
                    if (m) st[m[1]] = /disabled/.test(l) ? "Paused" : /printing/.test(l) ? "Printing" : "Ready";
                }
                page.printers = dests.split("\n").filter(s => s.trim()).map(n => ({
                    name: n.trim(), label: n.trim().replace(/_/g, " "), state: st[n.trim()] || "Ready", isDefault: n.trim() === defName
                }));
                page.loaded = true;
            }
        }
    }
    function run(cmd) { Quickshell.execDetached(cmd); refreshSoon.restart(); }
    Timer { id: refreshSoon; interval: 800; onTriggered: page.refresh() }

    SettingHeading {
        eyebrow: "Printers"
        title: "Printers & scanners"
        intro: "Printers on your network show up here by themselves. USB printers work as soon as you plug them in."
    }

    Rectangle {
        visible: page.cupsDown && page.loaded
        Layout.fillWidth: true
        implicitHeight: warnRow.implicitHeight + 24
        radius: Theme.rMd
        color: Theme.alpha(Theme.danger, 0.10)
        border.width: 1; border.color: Theme.alpha(Theme.danger, 0.4)
        RowLayout {
            id: warnRow
            anchors { fill: parent; margins: 12 }
            Icon { name: "print_disabled"; size: 20; color: Theme.danger }
            Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "The printing service isn't running yet. It starts when something asks to print, or after a restart." }
        }
    }

    SettingGroup {
        title: "Printers"
        Label {
            visible: page.loaded && page.printers.length === 0
            Layout.fillWidth: true
            Layout.margins: 16
            wrapMode: Text.Wrap
            dim: true
            text: "No printers found yet. Check the printer is on and on the same network, or add it by hand."
        }
        Repeater {
            model: page.printers
            SettingRow {
                required property var modelData
                inGroup: true
                icon: "print"
                title: modelData.label + (modelData.isDefault ? "  ·  default" : "")
                sub: modelData.state
                RowLayout {
                    spacing: 6
                    SettingButton { visible: !modelData.isDefault; text: "Make default"; onClicked: page.run(["lpoptions", "-d", modelData.name]) }
                    SettingButton { text: "Test page"; icon: "description"; onClicked: page.run(["lp", "-d", modelData.name, "-t", "Solace test page", "/usr/share/cups/data/testprint"]) }
                    SettingButton { text: "Queue"; icon: "list"; onClicked: { Ui.settingsOpen = false; Quickshell.execDetached(["system-config-printer", "--show-jobs", modelData.name]); } }
                }
            }
        }
        SettingRow {
            inGroup: true
            icon: "add"
            title: "Add a printer"
            sub: "For older printers, or ones that don't appear above."
            SettingButton { text: "Add…"; icon: "add"; onClicked: { Ui.settingsOpen = false; Quickshell.execDetached(["system-config-printer"]); } }
        }
    }

    SettingGroup {
        title: "Scanners"
        SettingRow {
            inGroup: true
            icon: "document_scanner"
            title: "Scan a document"
            sub: "Finds USB and network scanners, including the scanner in most all-in-one printers."
            SettingButton { text: "Open Document Scanner"; icon: "open_in_new"; onClicked: { Ui.settingsOpen = false; Quickshell.execDetached(["simple-scan"]); } }
        }
    }
}
