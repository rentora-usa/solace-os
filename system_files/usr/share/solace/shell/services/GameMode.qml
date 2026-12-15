pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Game mode: full performance, no notification popups, no locking or sleeping.
// Turning it off puts everything back the way it was. Games that know about
// Feral GameMode (most Steam games, via `gamemoderun`) get CPU tuning on top.
Singleton {
    id: root
    readonly property bool ready: true
    readonly property bool on: Settings.opts.gameMode
    property var saved: null

    function toggle() { Settings.opts.gameMode = !Settings.opts.gameMode; }

    onOnChanged: apply()
    Component.onCompleted: if (on) apply()
    function apply() {
        if (on && !saved) {
            saved = { profile: PowerProfiles.profile, dnd: Settings.opts.doNotDisturb, caffeine: Idle.caffeine };
            if (PowerProfiles.hasPerformanceProfile) PowerProfiles.profile = PowerProfile.Performance;
            Settings.opts.doNotDisturb = true;
            Idle.caffeine = true;
            Ui.toast("sports_esports", "Game mode on");
        } else if (!on && saved) {
            PowerProfiles.profile = saved.profile;
            Settings.opts.doNotDisturb = saved.dnd;
            Idle.caffeine = saved.caffeine;
            saved = null;
            Ui.toast("sports_esports", "Game mode off");
        }
    }
}
