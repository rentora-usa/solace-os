pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Connected monitors and their modes, from `niri msg --json outputs`.
Singleton {
    id: root
    property var outputs: []   // [{ name, label, modes: [{ id, w, h, hz, preferred }], current, scale }]

    function refresh() { proc.running = true; }
    function modeId(m) { return m.width + "x" + m.height + "@" + (m.refresh_rate / 1000).toFixed(3); }

    Process {
        id: proc
        command: ["niri", "msg", "--json", "outputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.outputs = Object.keys(data).sort().map(k => {
                        const o = data[k];
                        const modes = (o.modes || []).map(m => ({
                            id: root.modeId(m), w: m.width, h: m.height,
                            hz: Math.round(m.refresh_rate / 100) / 10, preferred: !!m.is_preferred
                        }));
                        const cur = o.current_mode !== null && o.current_mode !== undefined ? modes[o.current_mode] : null;
                        const label = [o.make, o.model].filter(s => s && s !== "Unknown").join(" ") || k;
                        return { name: k, label: label, modes: modes, current: cur ? cur.id : "", scale: o.logical ? o.logical.scale : 1 };
                    });
                } catch (e) {
                    root.outputs = [];
                }
            }
        }
    }
    // Store a change for one output; CompositorConfig writes it and niri applies it live.
    function set(name, key, value) {
        const all = Object.assign({}, Settings.opts.outputs || {});
        all[name] = Object.assign({}, all[name] || {}, { [key]: value });
        Settings.opts.outputs = all;
        refreshSoon.restart();
    }
    Timer { id: refreshSoon; interval: 900; onTriggered: root.refresh() }
}
