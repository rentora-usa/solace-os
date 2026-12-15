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
        // The Store catalog feeds "apps you could install" results; load it once per session.
        Component.onCompleted: if (!Store.loadedOnce && !Store.loading) Store.load(false)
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

        // Settings pages you can jump to by typing what they're about.
        readonly property var settingPages: [
            { page: "network", name: "Network", icon: "wifi", keywords: "wifi wi-fi internet ethernet vpn proxy hotspot" },
            { page: "bluetooth", name: "Bluetooth", icon: "bluetooth", keywords: "headphones pair devices" },
            { page: "sound", name: "Sound", icon: "volume_up", keywords: "volume audio speakers microphone output input" },
            { page: "displays", name: "Displays", icon: "desktop_windows", keywords: "monitor screen resolution scale refresh night light brightness arrange" },
            { page: "input", name: "Keyboard & mouse", icon: "keyboard", keywords: "keyboard layout language mouse touchpad trackpad scroll repeat" },
            { page: "printers", name: "Printers", icon: "print", keywords: "printer print scanner" },
            { page: "power", name: "Power", icon: "battery_charging_full", keywords: "battery sleep suspend lock screen off power mode" },
            { page: "appearance", name: "Appearance", icon: "palette", keywords: "theme accent color colour wallpaper dark light mode phase" },
            { page: "desktop", name: "Desktop", icon: "tune", keywords: "dock gaps animations reduce motion desktop icons widgets clipboard shortcuts workspaces" },
            { page: "apps", name: "Default apps", icon: "apps", keywords: "browser default open with mail" },
            { page: "backup", name: "Backup", icon: "backup", keywords: "backup restore copy files external drive" },
            { page: "phone", name: "Phone", icon: "smartphone", keywords: "phone android kde connect gsconnect sms" },
            { page: "datetime", name: "Date & time", icon: "schedule", keywords: "time zone clock date 24-hour hostname" },
            { page: "system", name: "Updates & snapshots", icon: "deployed_code_history", keywords: "update upgrade snapshot rollback version" },
            { page: "about", name: "About", icon: "info", keywords: "about system version hardware memory disk" }
        ]

        // Unit conversion: "10 km to mi", "72 f in c", "3.5 gb to mb"
        readonly property var units: ({
            mm: ["len", 0.001], cm: ["len", 0.01], m: ["len", 1], km: ["len", 1000],
            in: ["len", 0.0254], inch: ["len", 0.0254], inches: ["len", 0.0254], ft: ["len", 0.3048], feet: ["len", 0.3048], foot: ["len", 0.3048],
            yd: ["len", 0.9144], mi: ["len", 1609.344], mile: ["len", 1609.344], miles: ["len", 1609.344],
            mg: ["mass", 0.001], g: ["mass", 1], kg: ["mass", 1000], oz: ["mass", 28.349523125], lb: ["mass", 453.59237], lbs: ["mass", 453.59237], st: ["mass", 6350.29318],
            ml: ["vol", 0.001], l: ["vol", 1], floz: ["vol", 0.0295735], cup: ["vol", 0.236588], cups: ["vol", 0.236588], gal: ["vol", 3.78541],
            b: ["data", 1], kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12], kib: ["data", 1024], mib: ["data", 1048576], gib: ["data", 1073741824],
            s: ["time", 1], sec: ["time", 1], min: ["time", 60], h: ["time", 3600], hr: ["time", 3600], hours: ["time", 3600], day: ["time", 86400], days: ["time", 86400], week: ["time", 604800], weeks: ["time", 604800],
            kmh: ["speed", 1 / 3.6], mph: ["speed", 0.44704], ms: ["speed", 1], knots: ["speed", 0.514444],
            c: ["temp", 0], f: ["temp", 0], k: ["temp", 0]
        })
        function convert(raw) {
            const m = raw.toLowerCase().replace(/°/g, "").replace(/km\/h/g, "kmh").replace(/m\/s/g, "ms")
                .match(/^(-?\d*\.?\d+)\s*([a-z]+)\s+(?:to|in|as|=)\s+([a-z]+)$/);
            if (!m) return null;
            const v = parseFloat(m[1]), a = units[m[2]], b = units[m[3]];
            if (!a || !b || a[0] !== b[0]) return null;
            let r;
            if (a[0] === "temp") {
                const toC = { c: x => x, f: x => (x - 32) * 5 / 9, k: x => x - 273.15 }[m[2]];
                const fromC = { c: x => x, f: x => x * 9 / 5 + 32, k: x => x + 273.15 }[m[3]];
                r = fromC(toC(v));
            } else {
                r = v * a[1] / b[1];
            }
            const s = String(Math.round(r * 1e6) / 1e6);
            return { text: s + " " + m[3], value: s, from: m[1] + " " + m[2] };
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
            // bare arithmetic ("12*7", "(4+5)/3") works without the "="
            if (/^[\d\s.,+\-*/%^()]+$/.test(raw) && /\d/.test(raw) && /[+\-*/%^]/.test(raw.replace(/^-/, ""))) {
                const v = calc(raw);
                if (v !== null) {
                    const s = String(Math.round(v * 1e10) / 1e10);
                    out.push({ kind: "Result", name: s, sub: raw + " · Enter to copy", icon: "calculate", run: () => Quickshell.execDetached(["wl-copy", s]) });
                }
            }
            const conv = convert(raw);
            if (conv) out.push({ kind: "Result", name: conv.text, sub: conv.from + " · Enter to copy", icon: "straighten", run: () => Quickshell.execDetached(["wl-copy", conv.value]) });

            const appHits = apps.map(a => ({ a, s: Math.max(score(a.name, q), score(a.genericName, q) * 0.7, score((a.keywords || []).join(" "), q) * 0.5) }))
                .filter(x => x.s > 0).sort((x, y) => y.s - x.s).slice(0, 7);
            for (const { a } of appHits)
                out.push({ kind: "Apps", name: a.name, sub: a.genericName || a.comment || "", iconPath: Quickshell.iconPath(a.icon, "application-x-executable"), run: () => a.execute() });

            const cmdHits = commands.map(c => ({ c, s: Math.max(score(c.name, q), score(c.keywords, q) * 0.6) }))
                .filter(x => x.s > 0).sort((x, y) => y.s - x.s).slice(0, 4);
            for (const { c } of cmdHits)
                out.push({ kind: "Commands", name: c.name, sub: "", icon: c.icon, run: c.run });

            const setHits = settingPages.map(p => ({ p, s: Math.max(score(p.name, q), score(p.keywords, q) * 0.6) }))
                .filter(x => x.s >= 12).sort((x, y) => y.s - x.s).slice(0, 3);
            for (const { p } of setHits)
                out.push({ kind: "Settings", name: p.name, sub: "Open in Settings", icon: p.icon, run: () => { Ui.closeAll(); Ui.settingsPage = p.page; Ui.settingsOpen = true; } });

            for (const f of fileHits)
                out.push({ kind: "Files", name: f.split("/").pop() || f, sub: f.replace(Quickshell.env("HOME"), "~"), icon: f.endsWith("/") ? "folder" : "draft", run: () => Quickshell.execDetached(["gio", "open", f]) });

            // Apps you could install, then a way into the Store
            if (q.length >= 2 && !raw.startsWith("=") && !out.some(r => r.kind === "Result")) {
                const have = new Set(appHits.map(x => x.a.name.toLowerCase()));
                for (const a of Store.search(raw).filter(a => !Store.isInstalled(a.id) && !have.has(a.name.toLowerCase())).slice(0, 3))
                    out.push({ kind: "Store", name: a.name, sub: a.summary, iconPath: a.icon.startsWith("/") ? "file://" + a.icon : a.icon, run: () => { Ui.closeAll(); Ui.storeApp = a.id; Ui.storeOpen = true; } });
                out.push({ kind: "Store", name: "Search the Store for “" + raw + "”", sub: "", icon: "shopping_bag", run: () => { Ui.closeAll(); Ui.storeApp = ""; Ui.storeQuery = raw; Ui.storeOpen = true; } });
            }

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
                            Component.onCompleted: { if (Ui.launcherQuery) { text = Ui.launcherQuery; Ui.launcherQuery = ""; } forceActiveFocus(); }
                            Connections {
                                target: Ui
                                function onLauncherQueryChanged() { if (Ui.launcherQuery) { input.text = Ui.launcherQuery; Ui.launcherQuery = ""; } }
                            }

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
