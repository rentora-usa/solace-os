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
            property string wallpaper: "aurora"   // "aurora" or an absolute image path
            property bool clock24: false
            // Keyboard & mouse (written to ~/.config/solace/niri.kdl, live-reloaded by niri)
            property string keyboardLayouts: "us" // comma-separated xkb layouts, first is default
            property string keyboardOptions: ""   // xkb options, e.g. "grp:alt_shift_toggle"
            property int repeatDelay: 300         // ms
            property int repeatRate: 30           // keys per second
            property real mouseSpeed: 0           // -1..1
            property bool mouseNatural: false
            property bool mouseAccel: false       // false = flat profile
            property real touchpadSpeed: 0.2
            property bool touchpadNatural: true
            property bool touchpadTap: true
            property bool touchpadDwt: true
            property bool focusFollowsMouse: true
            // Windows
            property int gaps: 14
            // Displays: { "<connector>": { mode: "1920x1080@60.000", scale: 1.25 } }
            property var outputs: ({})
            // Power (seconds; 0 = never)
            property int lockAfter: 600
            property int screenOffAfter: 900
            property int suspendAfter: 0
            // Updates
            property string lastAnnouncedUpdate: ""
            property string lastSeenBuild: ""
            // Desktop
            property bool desktopIcons: true
            property var desktopPositions: ({})
            property bool widgetClock: true
            property bool widgetMedia: true
            property bool widgetWeather: false
            property bool widgetStats: false
            property bool widgetCalendar: false
            property bool widgetNotes: false
            property string weatherPlace: ""     // shown name, e.g. "Denver, Colorado"
            property real weatherLat: 0
            property real weatherLon: 0
            property bool weatherFahrenheit: false
            // Workspaces
            property bool hotCorner: true         // top-left corner opens the overview
            // Backup (rsync snapshots of the home folder to a drive)
            property string backupDest: ""       // mount point of the backup drive
            property bool backupAuto: true        // back up daily while the drive is connected
            // Phone link (KDE Connect)
            property bool phoneLink: false
            // Game mode: performance power profile, no notifications, no idle lock
            property bool gameMode: false
            // Tools
            property bool clipboardHistory: true
            property bool nightLight: false
            property int nightLightTemp: 4500
            // System
            property bool sandboxApps: true
            property bool autoStage: true
            // Dock
            property list<string> pinned: ["org.mozilla.firefox", "org.gnome.Nautilus", "kitty", "org.gnome.TextEditor", "solace-store", "solace-settings"]
            property bool storePinned: false       // one-time: add the Store to docks saved before it existed
        }
    }
}
