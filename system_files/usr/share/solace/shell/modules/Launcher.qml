import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services
import qs.widgets

// Launcher: "Search apps, files, commands…"
//   plain text  → apps, then commands, then files in $HOME
//   = 12*7      → calculator
//   > cmd       → run cmd in a terminal
LazyLoader {
    active: Ui.launcherOpen

    PanelWindow {
        id: win
        readonly property real openedAt: Date.now()
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        property string query: ""
        property int selected: 0
        property var fileHits: []
        readonly property bool browsing: query.trim() === ""

        // ---------------------------------------------------------------- data
        readonly property var commands: [
            { name: "Lock screen", icon: "lock", keywords: "lock away", run: () => { Ui.locked = true; } },
            { name: "Toggle day/night phase", icon: "contrast", keywords: "theme dark light night day phase", run: () => Ui.togglePhase() },
            { name: "Follow the sun", icon: "routine", keywords: "auto phase theme", run: () => Ui.autoPhase() },
            { name: "Settings", icon: "tune", keywords: "preferences accent", run: () => { Ui.settingsOpen = true; } },
            { name: "Update system", icon: "system_update_alt", keywords: "upgrade snapshot solace update", run: () => Quickshell.execDetached(["solace-terminal", "--hold", "solace", "update"]) },
            { name: "Roll back last update", icon: "history", keywords: "rollback snapshot undo restore", run: () => { Ui.rollbackOpen = true; } },
            { name: "Screenshot", icon: "screenshot_region", keywords: "capture print", run: () => Niri.action("screenshot") },
            { name: "Overview", icon: "grid_view", keywords: "workspaces expose windows", run: () => Niri.action("toggle-overview") },
            { name: "Log out", icon: "logout", keywords: "exit quit session", run: () => Niri.quit() },
            { name: "Suspend", icon: "bedtime", keywords: "sleep", run: () => Quickshell.execDetached(["systemctl", "suspend"]) },
            { name: "Restart", icon: "restart_alt", keywords: "reboot", run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
            { name: "Shut down", icon: "power_settings_new", keywords: "power off poweroff", run: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
        ]

        readonly property var apps: DesktopEntries.applications.values
            .filter(a => !a.noDisplay && !a.runInTerminal)
            .slice().sort((a, b) => a.name.localeCompare(b.name))

        function score(hay, q) {
            if (!hay) return 0;
            const h = hay.toLowerCase();
            if (h === q) return 100;
            if (h.startsWith(q)) return 60;
            if (h.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 40;
            if (h.includes(q)) return 20;
            // loose subsequence match ("ffx" → firefox)
            let i = 0;
            for (const c of h) if (c === q[i]) i++;
            return i === q.length ? 6 : 0;
        }

        // Tiny arithmetic parser: + - * / % ^ and parentheses. No eval.
        function calc(expr) {
            const toks = expr.replace(/,/g, ".").match(/\d*\.?\d+|[-+*/%^()]/g);
            if (!toks || toks.join("") !== expr.replace(/\s+/g, "").replace(/,/g, ".")) return null;
            let i = 0;
            const peek = () => toks[i], next = () => toks[i++];
            function atom() {
                const t = next();
                if (t === "(") { const v = sum(); if (next() !== ")") throw "paren"; return v; }
                if (t === "-") return -atom();
                if (t === "+") return atom();
                const n = parseFloat(t);
                if (isNaN(n)) throw "num";
                return n;
            }
            function pow() { const b = atom(); return peek() === "^" ? (next(), Math.pow(b, pow())) : b; }
            function product() {
                let v = pow();
                while (peek() === "*" || peek() === "/" || peek() === "%") {
                    const op = next(), r = pow();
                    v = op === "*" ? v * r : op === "/" ? v / r : v % r;
                }
                return v;
            }
            function sum() {
                let v = product();
                while (peek() === "+" || peek() === "-") { const op = next(), r = product(); v = op === "+" ? v + r : v - r; }
                return v;
            }
            try {
                const v = sum();
                return i === toks.length && isFinite(v) ? v : null;
            } catch (e) { return null; }
        }

        readonly property var results: {
            const raw = query.trim();
            const q = raw.toLowerCase();
            if (q === "") return [];
            const out = [];

            if (raw.startsWith("=")) {
                const v = calc(raw.slice(1));
                if (v !== null) {
                    const s = String(Math.round(v * 1e10) / 1e10);
                    out.push({ kind: "Result", name: s, sub: "Enter to copy", icon: "calculate", run: () => Quickshell.execDetached(["wl-copy", s]) });
                }
                return out;
            }
            if (raw.startsWith(">")) {
                const cmd = raw.slice(1).trim();
                if (cmd) out.push({ kind: "Run", name: cmd, sub: "Run in terminal", icon: "terminal", run: () => Quickshell.execDetached(["solace-terminal", "--hold", "sh", "-c", cmd]) });
                return out;
            }

            const appHits = apps.map(a => ({ a, s: Math.max(score(a.name, q), score(a.genericName, q) * 0.7, score((a.keywords || []).join(" "), q) * 0.5) }))
                .filter(x => x.s > 0).sort((x, y) => y.s - x.s).slice(0, 7);
            for (const { a } of appHits)
                out.push({ kind: "Apps", name: a.name, sub: a.genericName || a.comment || "", iconPath: Quickshell.iconPath(a.icon, "application-x-executable"), run: () => a.execute() });

            const cmdHits = commands.map(c => ({ c, s: Math.max(score(c.name, q), score(c.keywords, q) * 0.6) }))
                .filter(x => x.s > 0).sort((x, y) => y.s - x.s).slice(0, 4);
            for (const { c } of cmdHits)
                out.push({ kind: "Commands", name: c.name, sub: "", icon: c.icon, run: c.run });

            for (const f of fileHits)
                out.push({ kind: "Files", name: f.split("/").pop() || f, sub: f.replace(Quickshell.env("HOME"), "~"), icon: f.endsWith("/") ? "folder" : "draft", run: () => Quickshell.execDetached(["gio", "open", f]) });

            return out;
        }
        readonly property int count: browsing ? apps.length : results.length

        function activate(i) {
            if (browsing) {
                if (apps[i]) apps[i].execute();
            } else if (results[i]) {
                results[i].run();
            }
            Ui.launcherOpen = false;
        }

        // Files in $HOME, via fd. Debounced so typing stays smooth.
        Timer {
            id: fileDebounce
            interval: 160
            onTriggered: {
                const q = win.query.trim();
                if (q.length < 2 || q.startsWith("=") || q.startsWith(">")) { win.fileHits = []; return; }
                fileProc.command = ["fd", "--max-results", "5", "--ignore-case", "--max-depth", "6", "--", q, Quickshell.env("HOME")];
                fileProc.running = true;
            }
        }
        Process {
            id: fileProc
            stdout: StdioCollector {
                onStreamFinished: win.fileHits = text.split("\n").filter(l => l.length > 0)
            }
        }
        onQueryChanged: { selected = 0; fileDebounce.restart(); }

        // ---------------------------------------------------------------- view
        Rectangle {
            id: scrim
            anchors.fill: parent
            color: Theme.scrim
            opacity: 0
            Component.onCompleted: opacity = 1
            Behavior on opacity { NumberAnimation { duration: Theme.motion(180) } }
            MouseArea { anchors.fill: parent; onClicked: Ui.launcherOpen = false }
        }

        Surface {
            id: card
            width: 680
            height: Math.min(win.height * 0.62, column.implicitHeight + 20)
            anchors.horizontalCenter: parent.horizontalCenter
            y: win.height * 0.16 + (shown ? 0 : 14)
            opacity: shown ? 1 : 0
            radius: Theme.rLg
            property bool shown: false
            Component.onCompleted: shown = true
            Behavior on y { NumberAnimation { duration: Theme.motion(220); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(160) } }

            MouseArea { anchors.fill: parent } // swallow clicks so the scrim doesn't close us

            ColumnLayout {
                id: column
                anchors { fill: parent; margins: 10 }
                spacing: 8

                // Search field
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    radius: Theme.rSm + 2
                    color: Theme.elev2
                    border.width: 1
                    border.color: input.activeFocus ? Theme.alpha(Theme.accent, 0.5) : Theme.border

                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 10
                        Icon { name: "search"; size: 20; color: Theme.dim }
                        TextInput {
                            id: input
                            Layout.fillWidth: true
                            focus: true
                            color: Theme.text
                            selectionColor: Theme.alpha(Theme.accent, 0.35)
                            selectedTextColor: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 16
                            clip: true
                            onTextChanged: win.query = text
                            Component.onCompleted: forceActiveFocus()

                            Label {
                                visible: input.text.length === 0
                                text: "Search apps, files, commands…"
                                dim: true
                                font.pixelSize: 16
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Keys.onPressed: e => {
                                const cols = 6;
                                if (e.key === Qt.Key_Escape) { Ui.launcherOpen = false; e.accepted = true; }
                                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { win.activate(win.selected); e.accepted = true; }
                                else if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))) {
                                    win.selected = Math.min(win.count - 1, win.selected + (win.browsing && e.key === Qt.Key_Down ? cols : 1)); e.accepted = true;
                                } else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) {
                                    win.selected = Math.max(0, win.selected - (win.browsing && e.key === Qt.Key_Up ? cols : 1)); e.accepted = true;
                                } else if (win.browsing && e.key === Qt.Key_Right) { win.selected = Math.min(win.count - 1, win.selected + 1); e.accepted = true; }
                                else if (win.browsing && e.key === Qt.Key_Left) { win.selected = Math.max(0, win.selected - 1); e.accepted = true; }
                            }
                        }
                        Label { text: "esc"; role: "mono"; dim: true; font.pixelSize: 11 }
                    }
                }

                // Empty query: app grid of gradient tiles
                GridView {
                    id: grid
                    visible: win.browsing
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(3.2 * cellHeight, Math.ceil(count / 6) * cellHeight)
                    clip: true
                    cellWidth: width / 6
                    cellHeight: 104
                    model: win.browsing ? win.apps : []
                    currentIndex: win.selected
                    highlightFollowsCurrentItem: false
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        id: appCell
                        required property var modelData
                        required property int index
                        readonly property bool sel: win.selected === index
                        width: grid.cellWidth
                        height: grid.cellHeight
                        // staggered entrance: each tile rises in a beat after the last
                        opacity: 0
                        transform: Translate { id: rise; y: 14 }
                        Component.onCompleted: enter.start()
                        ParallelAnimation {
                            id: enter
                            SequentialAnimation {
                                PauseAnimation { duration: Date.now() - win.openedAt < 600 ? Theme.motion(Math.min(appCell.index, 17) * 18) : 0 }
                                ParallelAnimation {
                                    NumberAnimation { target: appCell; property: "opacity"; to: 1; duration: Theme.motion(220) }
                                    NumberAnimation { target: rise; property: "y"; to: 0; duration: Theme.motion(320); easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                                }
                            }
                        }

                        Rectangle {
                            anchors { fill: parent; margins: 4 }
                            radius: Theme.rMd - 2
                            border.width: 1
                            border.color: appCell.sel ? Theme.alpha(Theme.accent, 0.45) : "transparent"
                            gradient: Gradient {
                                orientation: Gradient.Vertical
                                GradientStop { position: 0; color: appCell.sel ? Theme.accentSoft : appMouse.containsMouse ? Theme.alpha(Theme.text, 0.04) : "transparent" }
                                GradientStop { position: 1; color: appCell.sel || appMouse.containsMouse ? Theme.elev2 : "transparent" }
                            }
                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width - 12
                                spacing: 8
                                IconImage {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitSize: 40
                                    scale: appMouse.pressed ? 0.88 : appCell.sel || appMouse.containsMouse ? 1.08 : 1
                                    Behavior on scale { NumberAnimation { duration: Theme.motion(180); easing.type: Easing.OutBack } }
                                    source: Quickshell.iconPath(appCell.modelData.icon, "application-x-executable")
                                }
                                Label {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: appCell.modelData.name
                                    font.pixelSize: 12
                                }
                            }
                        }
                        MouseArea {
                            id: appMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: win.selected = appCell.index
                            onClicked: win.activate(appCell.index)
                        }
                    }
                }

                // Typed query: grouped result list
                ListView {
                    id: list
                    visible: !win.browsing
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, win.height * 0.62 - 90)
                    clip: true
                    spacing: 2
                    model: win.results
                    currentIndex: win.selected
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Column {
                        id: entry
                        required property var modelData
                        required property int index
                        width: list.width

                        // Group heading when the kind changes (Apps / Commands / Files)
                        Label {
                            visible: entry.index === 0 || win.results[entry.index - 1].kind !== entry.modelData.kind
                            text: entry.modelData.kind
                            role: "eyebrow"
                            dim: true
                            topPadding: entry.index === 0 ? 4 : 12; bottomPadding: 4; leftPadding: 12
                        }

                    Rectangle {
                        id: row
                        readonly property var modelData: entry.modelData
                        readonly property int index: entry.index
                        readonly property bool sel: win.selected === index
                        width: list.width
                        height: 48
                        radius: Theme.rSm
                        color: sel ? Theme.accentSoft : rowMouse.containsMouse ? Theme.alpha(Theme.text, 0.04) : "transparent"

                        Rectangle {
                            visible: row.sel
                            width: 3; height: 20; radius: 1.5
                            anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
                            color: Theme.accent
                        }
                        RowLayout {
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            spacing: 12
                            Item {
                                implicitWidth: 28; implicitHeight: 28
                                IconImage {
                                    visible: !!row.modelData.iconPath
                                    anchors.centerIn: parent
                                    implicitSize: 28
                                    source: row.modelData.iconPath ?? ""
                                }
                                Icon {
                                    visible: !row.modelData.iconPath
                                    anchors.centerIn: parent
                                    name: row.modelData.icon ?? ""
                                    size: 20
                                    color: row.sel ? Theme.accent : Theme.dim
                                }
                            }
                            Label {
                                text: row.modelData.name
                                font.pixelSize: row.modelData.kind === "Result" ? 20 : 14
                                font.family: row.modelData.kind === "Result" || row.modelData.kind === "Run" ? Theme.fontMono : Theme.fontSans
                            }
                            Label {
                                Layout.fillWidth: true
                                text: row.modelData.sub
                                dim: true
                                font.pixelSize: 12
                            }
                            Label {
                                visible: row.sel
                                text: "↵"
                                role: "mono"
                                color: Theme.accent
                            }
                        }
                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: win.selected = row.index
                            onClicked: win.activate(row.index)
                        }
                    }
                    }
                }

                Label {
                    visible: !win.browsing && win.results.length === 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    horizontalAlignment: Text.AlignHCenter
                    text: "Nothing matches. Try “> command” or “= 2+2”"
                    dim: true
                }
            }
        }
    }
}
