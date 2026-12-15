//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma IconTheme Solace
import QtQuick
import Quickshell
import qs.modules
import qs.services

// Solace shell entry point. One wallpaper, bar and dock per screen; the
// overlay surfaces open on whichever screen has focus.
ShellRoot {
    // Background services with no UI of their own: referencing them here creates them.
    readonly property bool servicesUp: CompositorConfig.ready && Idle.ready && NightLight.ready && Clipboard.ready && Updates.ready && Store.ready && Phone.ready && GameMode.ready

    Variants {
        model: Quickshell.screens
        delegate: Component { Wallpaper {} }
    }
    Variants {
        model: Quickshell.screens
        delegate: Component { Desktop {} }
    }
    Variants {
        model: Quickshell.screens
        delegate: Component { Bar {} }
    }
    Variants {
        model: Quickshell.screens
        delegate: Component { Dock {} }
    }

    NotificationPopups {}
    Launcher {}
    ControlCenter {}
    SettingsPanel {}
    StorePanel {}
    RollbackDialog {}
    Osd {}
    UpdateCard {}
    WhatsNew {}
    ClipboardPanel {}
    ScreenshotToast {}
    Switcher {}
    LockScreen {}
}
