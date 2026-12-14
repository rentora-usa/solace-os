pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Per-user preferences, persisted to ~/.config/solace/settings.json.
// The solace CLI reads the same file.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/solace"
    readonly property alias opts: adapter
    property bool loaded: false

    FileView {
        id: file
        path: root.dir + "/settings.json"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: root.loaded = true
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                writeAdapter();
                root.loaded = true;
            }
        }

        JsonAdapter {
            id: adapter
            // Appearance
            property bool phaseAware: true        // continuous day/night shift
            property string phaseMode: "night"    // used when phaseAware is off
            property real sunrise: 6.75           // hours, 06:45
            property real sunset: 19.25           // hours, 19:15
            property string accent: "amber"
            // Behaviour
            property bool reduceMotion: false
            property bool batteryPercent: true
            property bool doNotDisturb: false
            // System
            property bool sandboxApps: true
            property bool autoStage: true
            // Dock
            property list<string> pinned: ["org.mozilla.firefox", "org.gnome.Nautilus", "kitty", "org.gnome.TextEditor", "solace-settings"]
        }
    }
}
