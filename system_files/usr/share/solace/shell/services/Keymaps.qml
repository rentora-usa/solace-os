pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Keyboard layouts known to xkeyboard-config (base.lst), for the layout picker.
Singleton {
    id: root
    property var layouts: []   // [{ value: "de(nodeadkeys)", label: "German (no dead keys)" }]

    FileView {
        path: "/usr/share/X11/xkb/rules/base.lst"
        printErrors: false
        onLoaded: {
            const out = [];
            let section = "";
            for (const raw of text().split("\n")) {
                if (raw.startsWith("! ")) { section = raw.slice(2).trim(); continue; }
                const m = raw.match(/^\s+(\S+)\s+(.*)$/);
                if (!m) continue;
                if (section === "layout") out.push({ value: m[1], label: m[2].trim() });
                else if (section === "variant") {
                    const v = m[2].match(/^(\S+):\s*(.*)$/);
                    if (v) out.push({ value: v[1] + "(" + m[1] + ")", label: v[2].trim() });
                }
            }
            root.layouts = out.sort((a, b) => a.label.localeCompare(b.label));
        }
    }
    function labelFor(value) { return (layouts.find(l => l.value === value) || { label: value }).label; }
}
