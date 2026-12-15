pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Warmer screen colours after sunset (wlsunset), following the same sunrise and
// sunset as the desktop phase, so the screen and the theme dim together.
Singleton {
    id: root
    readonly property bool ready: true
    readonly property bool on: Settings.opts.nightLight
    function hhmm(h) {
        const m = Math.round(h * 60) % 1440;
        return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0");
    }
    Process {
        id: proc
        running: root.on
        command: ["wlsunset", "-t", String(Settings.opts.nightLightTemp), "-T", "6500",
                  "-S", root.hhmm(Settings.opts.sunrise), "-s", root.hhmm(Settings.opts.sunset), "-d", "2700"]
        onExited: if (root.on) again.start()
    }
    Timer { id: again; interval: 4000; onTriggered: proc.running = root.on }
    // Restart when the schedule or warmth changes.
    onOnChanged: proc.running = on
    Connections {
        target: Settings.opts
        function onNightLightTempChanged() { root.restart(); }
        function onSunriseChanged() { root.restart(); }
        function onSunsetChanged() { root.restart(); }
    }
    function restart() { if (!on) return; proc.running = false; Qt.callLater(() => proc.running = root.on); }
}
