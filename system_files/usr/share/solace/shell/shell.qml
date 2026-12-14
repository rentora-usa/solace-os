//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma IconTheme Papirus-Dark
import QtQuick
import Quickshell
import qs.modules

// Solace shell entry point. One wallpaper, bar and dock per screen; the
// overlay surfaces open on whichever screen has focus.
ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Component { Wallpaper {} }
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
    RollbackDialog {}
    Osd {}
    LockScreen {}
}
