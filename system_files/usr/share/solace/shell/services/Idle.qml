pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

// Lock, screen-off and suspend timers from Settings → Power. Apps that inhibit
// idle (video players, presentations) are respected.
Singleton {
    id: root
    readonly property bool ready: true
    // "Keep awake" from the control center: pauses every idle timer until turned off.
    property bool caffeine: false

    IdleMonitor {
        enabled: Settings.opts.lockAfter > 0 && !root.caffeine
        timeout: Math.max(30, Settings.opts.lockAfter)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Ui.locked = true
    }
    IdleMonitor {
        enabled: Settings.opts.screenOffAfter > 0 && !root.caffeine
        timeout: Math.max(30, Settings.opts.screenOffAfter)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Niri.action("power-off-monitors")
    }
    IdleMonitor {
        enabled: Settings.opts.suspendAfter > 0 && !root.caffeine
        timeout: Math.max(60, Settings.opts.suspendAfter)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"])
    }
}
