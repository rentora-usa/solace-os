pragma Singleton
import QtQuick
import Quickshell

// The phase engine. `day` runs from 0.0 (night) to 1.0 (day) and moves
// continuously through dawn and dusk. Every Solace colour is mixed from it,
// so the whole desktop warms and dims gradually, not in a single switch.
Singleton {
    id: root

    // ------------------------------------------------------------ clock → phase
    property real minuteOfDay: currentMinute()
    function currentMinute() {
        const d = new Date();
        return d.getHours() * 60 + d.getMinutes() + d.getSeconds() / 60;
    }
    Timer {
        interval: 20000; running: true; repeat: true
        onTriggered: root.minuteOfDay = root.currentMinute()
    }

    function smoothstep(e0, e1, x) {
        const t = Math.max(0, Math.min(1, (x - e0) / (e1 - e0)));
        return t * t * (3 - 2 * t);
    }

    readonly property real twilight: 55 // minutes either side of sunrise/sunset
    readonly property real autoDay: {
        const rise = Settings.opts.sunrise * 60, set = Settings.opts.sunset * 60;
        return smoothstep(rise - twilight, rise + twilight, minuteOfDay)
             * (1 - smoothstep(set - twilight, set + twilight, minuteOfDay));
    }
    readonly property real targetDay: Settings.opts.phaseAware ? autoDay : (Settings.opts.phaseMode === "day" ? 1 : 0)

    property real day: targetDay
    Behavior on day { NumberAnimation { duration: root.motion(1400); easing.type: Easing.InOutCubic } }

    readonly property bool isDay: targetDay >= 0.5
    // 1.0 right at dawn/dusk, 0 at full day or full night; drives horizon glow.
    readonly property real dusk: 1 - Math.abs(day * 2 - 1)
    readonly property string phaseName: {
        if (targetDay > 0.98) return "Day";
        if (targetDay < 0.02) return "Night";
        return minuteOfDay < 12 * 60 ? "Dawn" : "Dusk";
    }

    // ------------------------------------------------------------ palettes (from the Solace site)
    readonly property QtObject night: QtObject {
        readonly property color bg: "#10151a"
        readonly property color elev: "#171e26"
        readonly property color elev2: "#1e2731"
        readonly property color text: "#edf0f2"
        readonly property color dim: "#93a0ab"
        readonly property color border: Qt.rgba(1, 1, 1, 0.09)
        readonly property color borderSoft: Qt.rgba(1, 1, 1, 0.05)
        readonly property color shadow: Qt.rgba(0, 0, 0, 0.6)
        readonly property color scrim: Qt.rgba(0.03, 0.05, 0.07, 0.55)
    }
    readonly property QtObject dayP: QtObject {
        readonly property color bg: "#f5f2ec"
        readonly property color elev: "#ffffff"
        readonly property color elev2: "#ece8e0"
        readonly property color text: "#191c1f"
        readonly property color dim: "#5c6570"
        readonly property color border: Qt.rgba(15 / 255, 15 / 255, 10 / 255, 0.10)
        readonly property color borderSoft: Qt.rgba(15 / 255, 15 / 255, 10 / 255, 0.05)
        readonly property color shadow: Qt.rgba(30 / 255, 20 / 255, 0, 0.25)
        readonly property color scrim: Qt.rgba(0.35, 0.30, 0.22, 0.28)
    }

    // name: [night, day, ink-on-night, ink-on-day, libadwaita accent]
    readonly property var accents: ({
        amber: ["#e7a94c", "#c07f1f", "#241a08", "#ffffff", "orange"],
        teal:  ["#4fb7b3", "#26827e", "#06201f", "#ffffff", "teal"],
        iris:  ["#9b8cf5", "#5e4fc9", "#160f33", "#ffffff", "purple"],
        rose:  ["#ef7f93", "#c2455c", "#2e0a12", "#ffffff", "pink"],
        moss:  ["#8fc46a", "#4f8a2b", "#13210a", "#ffffff", "green"],
        slate: ["#9fb3c8", "#4e6a85", "#111a24", "#ffffff", "slate"]
    })
    readonly property var accentNames: ["amber", "teal", "iris", "rose", "moss", "slate"]
    readonly property var accentSet: accents[Settings.opts.accent] ?? accents.amber
    readonly property var accent2Set: Settings.opts.accent === "teal" ? accents.amber : accents.teal

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }
    // Turns a "#rrggbb" string into a color value we can read .r/.g/.b from.
    function col(s) { return Qt.tint(s, "#00000000"); }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function accentFor(name, t) { const s = accents[name]; return mix(col(s[0]), col(s[1]), t); }

    readonly property color bg: mix(night.bg, dayP.bg, day)
    readonly property color elev: mix(night.elev, dayP.elev, day)
    readonly property color elev2: mix(night.elev2, dayP.elev2, day)
    readonly property color text: mix(night.text, dayP.text, day)
    readonly property color dim: mix(night.dim, dayP.dim, day)
    readonly property color border: mix(night.border, dayP.border, day)
    readonly property color borderSoft: mix(night.borderSoft, dayP.borderSoft, day)
    readonly property color shadow: mix(night.shadow, dayP.shadow, day)
    readonly property color scrim: mix(night.scrim, dayP.scrim, day)
    readonly property color accent: mix(col(accentSet[0]), col(accentSet[1]), day)
    readonly property color accentInk: mix(col(accentSet[2]), col(accentSet[3]), day)
    readonly property color accent2: mix(col(accent2Set[0]), col(accent2Set[1]), day)
    readonly property color accentSoft: alpha(accent, 0.14 - 0.01 * day)
    readonly property color danger: mix(col("#ec6a5e"), col("#c2453a"), day)
    readonly property color glass: alpha(bg, 0.78)
    readonly property real grain: 0.05 - 0.015 * day

    // ------------------------------------------------------------ type + shape
    readonly property string fontSans: "Inter"
    readonly property string fontDisplay: "Space Grotesk"
    readonly property string fontMono: "JetBrains Mono"
    readonly property string fontIcon: "Material Symbols Rounded"
    readonly property int rXs: 6
    readonly property int rSm: 8
    readonly property int rMd: 12
    readonly property int rLg: 16

    function motion(ms) { return Settings.opts.reduceMotion ? 0 : ms; }

    // ------------------------------------------------------------ keep apps in step
    // GTK/libadwaita apps, Firefox and kitty follow the freedesktop colour-scheme.
    function syncApps() {
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", isDay ? "prefer-light" : "prefer-dark"]);
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", isDay ? "adw-gtk3" : "adw-gtk3-dark"]);
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", isDay ? "Papirus-Light" : "Papirus-Dark"]);
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "accent-color", accentSet[4]]);
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "enable-animations", Settings.opts.reduceMotion ? "false" : "true"]);
    }
    onIsDayChanged: syncApps()
    onAccentSetChanged: syncApps()
    Connections {
        target: Settings.opts
        function onReduceMotionChanged() { root.syncApps(); }
    }
    Component.onCompleted: syncApps()
}
