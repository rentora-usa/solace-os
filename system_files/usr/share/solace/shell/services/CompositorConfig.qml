pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Turns Settings (keyboard, mouse, touchpad, gaps, displays) into
// ~/.config/solace/niri.kdl. The Solace niri config ends with
//   include optional=true "~/.config/solace/niri.kdl"
// so these values override the defaults, and niri live-reloads on every write.
Singleton {
    id: root
    readonly property bool ready: true
    readonly property string path: Settings.dir + "/niri.kdl"

    function q(s) { return "\"" + String(s).replace(/["\\]/g, "") + "\""; }
    // niri flags are switched on by being present; an absent flag is off.
    function flag(L, indent, name, on) { if (on) L.push(indent + name); }
    function num(v, lo, hi, d) {
        const n = Number(v);
        return Number.isFinite(n) ? Math.max(lo, Math.min(hi, n)) : d;
    }

    // "us, de(nodeadkeys)" → layout "us,de", variant ",nodeadkeys"
    function xkb(spec) {
        const items = String(spec || "us").split(",").map(s => s.trim())
            .filter(s => /^[a-z0-9_]+(\([a-z0-9_-]+\))?$/i.test(s));
        if (!items.length) items.push("us");
        const layouts = items.map(s => s.replace(/\(.*\)/, ""));
        const variants = items.map(s => (s.match(/\((.*)\)/) || [, ""])[1]);
        return { layout: layouts.join(","), variant: variants.some(v => v) ? variants.join(",") : "" };
    }

    readonly property string text: {
        const o = Settings.opts;
        const k = xkb(o.keyboardLayouts);
        const L = [];
        L.push("// Written by Solace Settings. Edits here are replaced when settings change.");
        L.push("// For full control of niri, copy /usr/share/solace/niri/config.kdl to ~/.config/niri/config.kdl.");
        L.push("input {");
        L.push("    keyboard {");
        L.push("        xkb {");
        L.push("            layout " + q(k.layout));
        if (k.variant) L.push("            variant " + q(k.variant));
        if (o.keyboardOptions) L.push("            options " + q(o.keyboardOptions));
        L.push("        }");
        L.push("        repeat-delay " + Math.round(num(o.repeatDelay, 150, 1000, 300)));
        L.push("        repeat-rate " + Math.round(num(o.repeatRate, 10, 80, 30)));
        L.push("    }");
        L.push("    touchpad {");
        flag(L, "        ", "tap", o.touchpadTap);
        flag(L, "        ", "natural-scroll", o.touchpadNatural);
        flag(L, "        ", "dwt", o.touchpadDwt);
        L.push("        accel-speed " + num(o.touchpadSpeed, -1, 1, 0.2).toFixed(2));
        L.push("    }");
        L.push("    mouse {");
        flag(L, "        ", "natural-scroll", o.mouseNatural);
        L.push("        accel-speed " + num(o.mouseSpeed, -1, 1, 0).toFixed(2));
        L.push("        accel-profile " + q(o.mouseAccel ? "adaptive" : "flat"));
        L.push("    }");
        flag(L, "    ", "focus-follows-mouse max-scroll-amount=\"0%\"", o.focusFollowsMouse);
        L.push("}");
        if (o.reduceMotion) L.push("animations {\n    off\n}");
        if (o.hotCorner === false) L.push("gestures {\n    hot-corners {\n        off\n    }\n}");
        L.push("layout {");
        L.push("    gaps " + Math.round(num(o.gaps, 0, 48, 14)));
        L.push("}");
        const outs = o.outputs || {};
        for (const name of Object.keys(outs)) {
            const cfg = outs[name] || {};
            if (!/^[\w.-]+$/.test(name)) continue;
            L.push("output " + q(name) + " {");
            if (cfg.mode && /^\d+x\d+(@[\d.]+)?$/.test(cfg.mode)) L.push("    mode " + q(cfg.mode));
            if (cfg.scale) L.push("    scale " + num(cfg.scale, 0.5, 4, 1));
            if (typeof cfg.x === "number" && typeof cfg.y === "number") L.push("    position x=" + Math.round(cfg.x) + " y=" + Math.round(cfg.y));
            L.push("}");
        }
        return L.join("\n") + "\n";
    }

    // Write only when the result changes, and only once settings are loaded,
    // so a fresh login never clobbers the file with defaults mid-load.
    FileView {
        id: file
        path: root.path
        printErrors: false
    }
    Timer {
        id: debounce
        interval: 250
        onTriggered: if (Settings.loaded && file.text() !== root.text) file.setText(root.text)
    }
    onTextChanged: debounce.restart()
    Connections { target: Settings; function onLoadedChanged() { debounce.restart(); } }
}
