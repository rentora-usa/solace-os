import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.widgets

// Phase, accent palette (with live preview) and wallpaper.
ColumnLayout {
    id: page
    spacing: 10

    SettingHeading { eyebrow: "Appearance"; title: "Phase & palette" }

    // Live preview: window chrome, editor tokens, terminal prompt
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 210
        radius: Theme.rMd
        color: Theme.bg
        border.width: 1
        border.color: Theme.border
        clip: true

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.accentSoft }
                GradientStop { position: 0.6; color: "transparent" }
            }
        }
        RowLayout {
            anchors { fill: parent; margins: 18 }
            spacing: 14

            // editor
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 10
                color: Theme.elev
                border.width: 1; border.color: Theme.border
                ColumnLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 8
                    RowLayout {
                        spacing: 6
                        Repeater { model: ["#ec6a5e", "#f4bf4f", "#61c454"]; Rectangle { required property string modelData; width: 9; height: 9; radius: 4.5; color: modelData } }
                        Label { Layout.leftMargin: 6; text: "editor — main.rs"; role: "mono"; dim: true; font.pixelSize: 11 }
                    }
                    Text {
                        textFormat: Text.StyledText
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                        lineHeight: 1.25
                        color: Theme.text
                        readonly property string kw: Theme.accent.toString()
                        readonly property string fn: Theme.accent2.toString()
                        readonly property string dm: Theme.dim.toString()
                        text: `<font color="${kw}">fn</font> <font color="${fn}">main</font>() {<br>`
                            + `&nbsp;&nbsp;<font color="${kw}">match</font> Phase::<font color="${fn}">detect</font>() {<br>`
                            + `&nbsp;&nbsp;&nbsp;&nbsp;Phase::Day =&gt; theme::<font color="${fn}">warm</font>(),<br>`
                            + `&nbsp;&nbsp;&nbsp;&nbsp;Phase::Night =&gt; theme::<font color="${fn}">dim</font>(),<br>`
                            + `&nbsp;&nbsp;}<br>}  <font color="${dm}">// ${Theme.phaseName.toLowerCase()}</font>`
                    }
                }
            }
            // terminal
            Rectangle {
                Layout.preferredWidth: 250
                Layout.fillHeight: true
                radius: 10
                color: Theme.mix(Theme.bg, Theme.elev2, 0.4)
                border.width: 1; border.color: Theme.border
                Text {
                    anchors { fill: parent; margins: 12 }
                    textFormat: Text.StyledText
                    font.family: Theme.fontMono
                    font.pixelSize: 12
                    lineHeight: 1.3
                    color: Theme.text
                    text: `<font color="${Theme.accent2}">❯</font> solace status<br>`
                        + `snapshot ${Snapshots.snapNo(Snapshots.booted)} <font color="${Theme.dim}">· ${Theme.phaseName.toLowerCase()}</font><br><br>`
                        + `<font color="${Theme.accent2}">❯</font> solace update<br>`
                        + `<font color="${Theme.accent}">◆</font> staged as snapshot ${Number(Snapshots.snapNo(Snapshots.booted)) + 1 || "–"}<br>`
                        + `<font color="${Theme.accent2}">❯</font> <font color="${Theme.accent}">▍</font>`
                }
            }
        }
    }

    SettingRow {
        title: "Phase-aware theming"
        sub: "The desktop warms by day and dims by night, gradually and not in a single switch. Right now: " + Theme.phaseName.toLowerCase() + "."
        Toggle { checked: Settings.opts.phaseAware; onToggled: v => Settings.opts.phaseAware = v }
    }
    SettingRow {
        visible: !Settings.opts.phaseAware
        title: "Fixed phase"
        sub: "Used while phase-aware theming is off. Super+P flips it."
        Repeater {
            model: [{ id: "day", icon: "light_mode" }, { id: "night", icon: "dark_mode" }]
            IconButton {
                required property var modelData
                icon: modelData.icon
                active: Settings.opts.phaseMode === modelData.id
                onClicked: Settings.opts.phaseMode = modelData.id
            }
        }
    }
    SettingRow {
        visible: Settings.opts.phaseAware
        title: "Sunrise & sunset"
        sub: "The phase begins shifting about an hour either side of these times."
        Repeater {
            model: [{ key: "sunrise", icon: "wb_twilight" }, { key: "sunset", icon: "nights_stay" }]
            Rectangle {
                required property var modelData
                width: tRow.implicitWidth + 16; height: 32
                radius: Theme.rSm
                color: Theme.elev
                border.width: 1; border.color: Theme.border
                Row {
                    id: tRow
                    anchors.centerIn: parent
                    spacing: 6
                    IconButton { width: 22; height: 22; icon: "remove"; iconSize: 14; onClicked: Settings.opts[parent.parent.modelData.key] = Math.max(0, Settings.opts[parent.parent.modelData.key] - 0.25) }
                    Icon { name: parent.parent.modelData.icon; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        role: "mono"
                        readonly property real h: Settings.opts[parent.parent.modelData.key]
                        text: String(Math.floor(h)).padStart(2, "0") + ":" + String(Math.round((h % 1) * 60)).padStart(2, "0")
                    }
                    IconButton { width: 22; height: 22; icon: "add"; iconSize: 14; onClicked: Settings.opts[parent.parent.modelData.key] = Math.min(23.75, Settings.opts[parent.parent.modelData.key] + 0.25) }
                }
            }
        }
    }
    SettingRow {
        title: "Accent palette"
        sub: "Applies to windows, editor tokens, terminal prompts and GTK apps."
        Repeater {
            model: Theme.accentNames
            Rectangle {
                id: swatch
                required property string modelData
                readonly property bool sel: Settings.opts.accent === modelData
                readonly property color tone: Theme.accentFor(modelData, Theme.day)
                width: 30; height: 30; radius: 15
                color: "transparent"
                border.width: 2
                border.color: sel ? Theme.text : "transparent"
                Rectangle {
                    anchors { fill: parent; margins: 4 }
                    radius: width / 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: swatch.tone }
                        GradientStop { position: 1; color: Theme.mix(swatch.tone, Theme.accent2, 0.5) }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Settings.opts.accent = parent.modelData }
            }
        }
    }

    // ------------------------------------------------ wallpaper
    property var pictures: []
    Process {
        running: true
        command: ["sh", "-c", "find \"$HOME/Pictures\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | head -n 11"]
        stdout: StdioCollector { onStreamFinished: page.pictures = text.split("\n").filter(s => s) }
    }
    SettingGroup {
        title: "Wallpaper"
        Flow {
            Layout.fillWidth: true
            Layout.margins: 14
            spacing: 12
            Repeater {
                model: ["aurora"].concat(page.pictures)
                Rectangle {
                    required property string modelData
                    readonly property bool sel: Settings.opts.wallpaper === modelData
                    width: 150; height: 92
                    radius: Theme.rSm + 2
                    color: "transparent"
                    border.width: 2
                    border.color: sel ? Theme.accent : wm.containsMouse ? Theme.border : "transparent"
                    Image {
                        anchors { fill: parent; margins: 4 }
                        source: parent.modelData === "aurora"
                            ? "file:///usr/share/solace/wallpapers/" + (Theme.isDay ? "day" : "night") + "-1920x1080.png"
                            : "file://" + parent.modelData
                        sourceSize.width: 300
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        layer.enabled: true
                    }
                    Rectangle {
                        visible: parent.modelData === "aurora"
                        anchors { left: parent.left; bottom: parent.bottom; margins: 9 }
                        width: tag.implicitWidth + 12; height: 20; radius: 6
                        color: Theme.alpha(Theme.bg, 0.75)
                        Label { id: tag; anchors.centerIn: parent; text: "Aurora · follows phase"; font.pixelSize: 10 }
                    }
                    MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Settings.opts.wallpaper = parent.modelData }
                }
            }
        }
        SettingRow {
            inGroup: true
            icon: "photo_library"
            title: "Use your own pictures"
            sub: "Pick any image, or put pictures in ~/Pictures and they appear above."
            SettingButton {
                text: "Choose…"; icon: "image"
                // The picker is a normal window, so step out of Settings while it's open.
                onClicked: {
                    Ui.settingsOpen = false;
                    Quickshell.execDetached(["sh", "-c", "p=$(zenity --file-selection --title='Choose a wallpaper' --file-filter='Images | *.png *.jpg *.jpeg *.webp *.PNG *.JPG *.JPEG') && qs -p /usr/share/solace/shell ipc call wallpaper set \"$p\"; qs -p /usr/share/solace/shell ipc call settings open appearance"]);
                }
            }
        }
    }
}
