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
                        const lg = o.logical || {};
                        return { name: k, label: label, modes: modes, current: cur ? cur.id : "", scale: lg.scale ?? 1,
                                 x: lg.x ?? 0, y: lg.y ?? 0, w: lg.width ?? (cur ? cur.w : 1920), h: lg.height ?? (cur ? cur.h : 1080) };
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
    // Save where every screen sits (logical pixels), shifted so the top-left one is at 0,0.
    function arrange(rects) {
        const minX = Math.min(...rects.map(r => r.x)), minY = Math.min(...rects.map(r => r.y));
        const all = Object.assign({}, Settings.opts.outputs || {});
        for (const r of rects) all[r.name] = Object.assign({}, all[r.name] || {}, { x: Math.round(r.x - minX), y: Math.round(r.y - minY) });
        Settings.opts.outputs = all;
        refreshSoon.restart();
    }
    Timer { id: refreshSoon; interval: 900; onTriggered: root.refresh() }
}
