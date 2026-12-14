import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// Solace Settings: Appearance (phase + accent with live preview), Behaviour, System (snapshots), About.
LazyLoader {
    active: Ui.settingsOpen

    PanelWindow {
        id: win
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: Theme.scrim
            MouseArea { anchors.fill: parent; onClicked: Ui.settingsOpen = false }
        }

        // ---------------------------------------------------------------- small building blocks
        component Row_: Rectangle {
            id: r
            property string title
            property string sub
            default property alias trailing: slot.data
            Layout.fillWidth: true
            implicitHeight: Math.max(58, textCol.implicitHeight + 24)
            radius: Theme.rMd
            color: Theme.alpha(Theme.elev2, 0.55)
            border.width: 1
            border.color: Theme.borderSoft
            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 14 }
                spacing: 16
                ColumnLayout {
                    id: textCol
                    Layout.fillWidth: true
                    spacing: 2
                    Label { Layout.fillWidth: true; text: r.title; font.pixelSize: 14; font.weight: Font.Medium }
                    Label { Layout.fillWidth: true; text: r.sub; dim: true; font.pixelSize: 12; visible: text.length > 0; wrapMode: Text.Wrap; elide: Text.ElideNone }
                }
                Row { id: slot; spacing: 8 }
            }
        }
        component Heading: ColumnLayout {
            property string eyebrow
            property string title
            spacing: 4
            Layout.bottomMargin: 6
            Label { text: parent.eyebrow; role: "eyebrow"; color: Theme.accent }
            Label { text: parent.title; role: "display"; font.pixelSize: 24; font.weight: Font.Bold }
        }
        component Button_: Rectangle {
            id: b
            property string text
            property bool primary: false
            property bool danger: false
            property bool enabled_: true
            signal clicked()
            implicitWidth: bl.implicitWidth + 26
            implicitHeight: 34
            radius: Theme.rSm
            opacity: enabled_ ? 1 : 0.5
            color: primary ? (danger ? Theme.danger : Theme.accent) : bm.containsMouse ? Theme.elev2 : "transparent"
            border.width: primary ? 0 : 1
            border.color: Theme.border
            Label { id: bl; anchors.centerIn: parent; text: b.text; font.weight: Font.DemiBold; font.family: Theme.fontDisplay; color: b.primary ? Theme.accentInk : Theme.text }
            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (b.enabled_) b.clicked() }
        }

        Surface {
            id: card
            width: Math.min(980, win.width - 80)
            height: Math.min(660, win.height - 120)
            anchors.centerIn: parent
            anchors.verticalCenterOffset: shown ? 0 : 16
            opacity: shown ? 1 : 0
            radius: Theme.rLg
            property bool shown: false
            Component.onCompleted: shown = true
            Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: Theme.motion(240); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(180) } }
            focus: true
            Keys.onEscapePressed: Ui.settingsOpen = false

            MouseArea { anchors.fill: parent }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // ------------------------------------------------ sidebar
                Rectangle {
                    Layout.fillHeight: true
                    implicitWidth: 230
                    color: Theme.alpha(Theme.elev2, 0.5)
                    radius: Theme.rLg
                    Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: Theme.rLg; color: parent.color }
                    Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: 1; color: Theme.border }

                    ColumnLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 4

                        RowLayout {
                            Layout.margins: 6
                            Layout.bottomMargin: 16
                            spacing: 9
                            LogoMark { size: 22 }
                            Label { text: "Settings"; role: "display"; font.pixelSize: 17 }
                        }

                        Repeater {
                            model: [
                                { id: "appearance", icon: "palette", label: "Appearance" },
                                { id: "behaviour", icon: "tune", label: "Behaviour" },
                                { id: "system", icon: "deployed_code_history", label: "Updates & snapshots" },
                                { id: "about", icon: "info", label: "About" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: Ui.settingsPage === modelData.id
                                Layout.fillWidth: true
                                implicitHeight: 38
                                radius: 7
                                color: sel ? Theme.accentSoft : navMouse.containsMouse ? Theme.alpha(Theme.text, 0.05) : "transparent"
                                RowLayout {
                                    anchors { fill: parent; leftMargin: 10 }
                                    spacing: 10
                                    Icon { name: parent.parent.modelData.icon; size: 18; fill: parent.parent.sel ? 1 : 0; color: parent.parent.sel ? Theme.accent : Theme.dim }
                                    Label { text: parent.parent.modelData.label; color: parent.parent.sel ? Theme.text : Theme.dim; font.weight: parent.parent.sel ? Font.DemiBold : Font.Normal; horizontalAlignment: Text.AlignLeft; Layout.fillWidth: true }
                                }
                                MouseArea { id: navMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.settingsPage = parent.modelData.id }
                            }
                        }
                        Item { Layout.fillHeight: true }
                        Label { Layout.margins: 6; text: "Solace " + SysInfo.version + " · " + SysInfo.codename; role: "mono"; dim: true; font.pixelSize: 11 }
                    }
                }

                // ------------------------------------------------ pages
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: pages.implicitHeight + 56
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: pages
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 28 }
                        spacing: 10

                        // ============ Appearance
                        ColumnLayout {
                            visible: Ui.settingsPage === "appearance"
                            Layout.fillWidth: true
                            spacing: 10

                            Heading { eyebrow: "Appearance"; title: "Phase & palette" }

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

                            Row_ {
                                title: "Phase-aware theming"
                                sub: "The desktop warms by day and dims by night, gradually and not in a single switch. Right now: " + Theme.phaseName.toLowerCase() + "."
                                Toggle { checked: Settings.opts.phaseAware; onToggled: v => Settings.opts.phaseAware = v }
                            }
                            Row_ {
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
                            Row_ {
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
                            Row_ {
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
                        }

                        // ============ Behaviour
                        ColumnLayout {
                            visible: Ui.settingsPage === "behaviour"
                            Layout.fillWidth: true
                            spacing: 10
                            Heading { eyebrow: "Behaviour"; title: "How Solace feels" }
                            Row_ {
                                title: "Reduce motion"
                                sub: "Removes animations across the shell and GTK apps."
                                Toggle { checked: Settings.opts.reduceMotion; onToggled: v => Settings.opts.reduceMotion = v }
                            }
                            Row_ {
                                title: "Show battery percentage"
                                Toggle { checked: Settings.opts.batteryPercent; onToggled: v => Settings.opts.batteryPercent = v }
                            }
                            Row_ {
                                title: "Do not disturb"
                                sub: "Hold notification popups. Critical alerts still come through."
                                Toggle { checked: Settings.opts.doNotDisturb; onToggled: v => Settings.opts.doNotDisturb = v }
                            }
                            Row_ {
                                title: "Sandbox new apps by default"
                                sub: "`solace install` uses isolated Flatpak sandboxes. Turn off to layer system packages instead."
                                Toggle { checked: Settings.opts.sandboxApps; onToggled: v => Settings.opts.sandboxApps = v }
                            }
                            Row_ {
                                title: "Keyboard shortcuts"
                                sub: "Super+Space launcher · Super+Enter terminal · Super+←/→ move focus · Ctrl+Alt+1–9 workspaces · Super+P phase · Super+Shift+R roll back · Super+Shift+/ all shortcuts"
                            }
                        }

                        // ============ System
                        ColumnLayout {
                            visible: Ui.settingsPage === "system"
                            Layout.fillWidth: true
                            spacing: 10
                            Component.onCompleted: Snapshots.refresh()
                            Heading { eyebrow: "Updates & snapshots"; title: "Atomic, and always reversible" }

                            // Snapshot timeline
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: timeline.implicitHeight + 28
                                radius: Theme.rMd
                                color: Theme.alpha(Theme.elev2, 0.55)
                                border.width: 1; border.color: Theme.borderSoft
                                ColumnLayout {
                                    id: timeline
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                    spacing: 0
                                    Repeater {
                                        model: [
                                            { d: Snapshots.staged, tag: "staged · applies on reboot", color: Theme.accent },
                                            { d: Snapshots.booted, tag: "running now", color: Theme.accent2 },
                                            { d: Snapshots.fallback, tag: "fallback · Super+Shift+R", color: Theme.dim }
                                        ].filter(x => x.d)
                                        delegate: RowLayout {
                                            required property var modelData
                                            required property int index
                                            Layout.fillWidth: true
                                            spacing: 14
                                            Item {
                                                implicitWidth: 14; implicitHeight: 46
                                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 2; height: parent.height; color: Theme.border }
                                                Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: parent.parent.modelData.color; border.width: 3; border.color: Theme.elev }
                                            }
                                            Label { text: "snapshot " + Snapshots.snapNo(parent.modelData.d); role: "mono"; font.pixelSize: 14; font.weight: Font.DemiBold }
                                            Label { text: parent.modelData.tag; dim: true; font.pixelSize: 12 }
                                            Item { Layout.fillWidth: true }
                                            Label { text: Snapshots.when(parent.modelData.d); role: "mono"; dim: true; font.pixelSize: 11 }
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Button_ { text: Snapshots.busy ? "Working…" : "Check for updates"; primary: true; enabled_: !Snapshots.busy; onClicked: Snapshots.update() }
                                Button_ { text: "Roll back…"; enabled_: !!Snapshots.fallback && !Snapshots.busy; onClicked: { Ui.closeAll(); Ui.rollbackOpen = true; } }
                                Button_ { text: "Reboot to apply"; visible: !!Snapshots.staged; onClicked: Snapshots.reboot() }
                            }

                            Label {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                font.pixelSize: 12
                                visible: text.length > 0
                                color: Snapshots.lastError ? Theme.danger : Snapshots.staged ? Theme.accent : Theme.dim
                                text: Snapshots.busy ? "Downloading the latest snapshot. This can take a few minutes; keep working."
                                    : Snapshots.lastError ? Snapshots.lastError
                                    : Snapshots.staged ? "Snapshot " + Snapshots.snapNo(Snapshots.staged) + " is ready. Reboot to switch to it."
                                    : Snapshots.lastAction === "update" ? "You're on the latest snapshot."
                                    : ""
                            }

                            Row_ {
                                title: "Auto-stage updates overnight"
                                sub: "Downloads the next snapshot around 03:30. Solace never reboots on its own."
                                Toggle {
                                    checked: Settings.opts.autoStage
                                    onToggled: v => { Settings.opts.autoStage = v; Snapshots.setAutoStage(v); }
                                }
                            }
                        }

                        // ============ About
                        ColumnLayout {
                            visible: Ui.settingsPage === "about"
                            Layout.fillWidth: true
                            spacing: 14
                            RowLayout {
                                spacing: 18
                                LogoMark { size: 72 }
                                ColumnLayout {
                                    spacing: 2
                                    Label { text: "Solace OS"; role: "display"; font.pixelSize: 30; font.weight: Font.Bold }
                                    Label { text: "An operating system that keeps pace with you."; dim: true }
                                }
                            }
                            Repeater {
                                model: [
                                    ["Version", SysInfo.version + " “" + SysInfo.codename + "”"],
                                    ["Snapshot", Snapshots.snapNo(Snapshots.booted)],
                                    ["Kernel", SysInfo.kernel],
                                    ["Base", "Fedora " + SysInfo.fedora + " (bootc)"],
                                    ["Compositor", "niri · Wayland"],
                                    ["License", "GPL-3.0"]
                                ]
                                delegate: RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Label { Layout.preferredWidth: 140; text: parent.modelData[0]; role: "eyebrow"; dim: true }
                                    Label { Layout.fillWidth: true; text: parent.modelData[1]; role: "mono" }
                                }
                            }
                        }
                    }
                }
            }

            IconButton {
                anchors { top: parent.top; right: parent.right; margins: 12 }
                icon: "close"
                onClicked: Ui.settingsOpen = false
            }
        }
    }
}
