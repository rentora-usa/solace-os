import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services
import qs.widgets

// The desktop: files from ~/Desktop on a grid (drag to arrange, double-click to
// open, F2 rename, Delete to trash, drop files in), a right-click menu, and the
// clock and media widgets. Sits just above the wallpaper, under every window.
PanelWindow {
    id: desk
    required property var modelData
    screen: modelData

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "solace-desktop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Normal   // stay clear of the bar
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // Files go on the first screen only; widgets on every screen.
    readonly property bool primary: Quickshell.screens.length === 0 || Quickshell.screens[0] === modelData
    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: home + "/Desktop"
    readonly property color ink: Theme.isDay ? "#1b2128" : "#f1f3f5"
    readonly property color shadow: Theme.isDay ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(0, 0, 0, 0.75)

    // ------------------------------------------------------------ grid
    readonly property int cellW: 96
    readonly property int cellH: 108
    readonly property int padX: 18
    readonly property int padY: 14
    readonly property int rows: Math.max(1, Math.floor((height - padY - 110) / cellH))   // keep clear of the dock
    readonly property int cols: Math.max(1, Math.floor((width - padX - 420) / cellW))   // keep clear of widgets
    property var cells: ({})          // fileName → { c, r }
    property var selected: ({})       // fileName → true
    property string renaming: ""
    property string pendingRename: ""

    property bool dirReady: false
    Process { running: true; command: ["mkdir", "-p", desk.dir]; onExited: desk.dirReady = true }

    FolderListModel {
        id: files
        folder: desk.dirReady ? "file://" + desk.dir : ""
        showDirsFirst: true
        showHidden: false
        sortField: FolderListModel.Name
        onCountChanged: relayout.restart()
        onStatusChanged: relayout.restart()
    }
    Connections { target: Settings.opts; function onDesktopPositionsChanged() { relayout.restart(); } }
    onRowsChanged: relayout.restart()
    onColsChanged: relayout.restart()
    Timer { id: relayout; interval: 30; onTriggered: desk.layout() }

    function key(c, r) { return c + ":" + r; }
    function layout() {
        const saved = Settings.opts.desktopPositions || {};
        const taken = {};
        const out = {};
        const names = [];
        for (let i = 0; i < files.count; i++) names.push(files.get(i, "fileName"));
        // saved spots first
        for (const n of names) {
            const p = saved[n];
            if (p && p.c < cols && p.r < rows && !taken[key(p.c, p.r)]) { out[n] = { c: p.c, r: p.r }; taken[key(p.c, p.r)] = true; }
        }
        // then fill columns top to bottom, left to right
        let c = 0, r = 0;
        for (const n of names) {
            if (out[n]) continue;
            while (taken[key(c, r)]) { r++; if (r >= rows) { r = 0; c++; } }
            out[n] = { c: c, r: r };
            taken[key(c, r)] = true;
        }
        cells = out;
        if (pendingRename && out[pendingRename]) { select([pendingRename]); renaming = pendingRename; pendingRename = ""; }
    }
    function cellAt(x, y) {
        return { c: Math.max(0, Math.min(cols - 1, Math.round((x - padX) / cellW))), r: Math.max(0, Math.min(rows - 1, Math.round((y - padY) / cellH))) };
    }
    function place(name, c, r) {
        const saved = Object.assign({}, Settings.opts.desktopPositions || {});
        const old = cells[name];
        // swap with whatever is there
        for (const n in cells) if (n !== name && cells[n].c === c && cells[n].r === r && old) saved[n] = { c: old.c, r: old.r };
        saved[name] = { c: c, r: r };
        Settings.opts.desktopPositions = saved;
    }

    // ------------------------------------------------------------ file actions
    function pathOf(name) { return dir + "/" + name; }
    function selectedNames() { return Object.keys(selected).filter(n => cells[n]); }
    function select(list) { const s = {}; for (const n of list) s[n] = true; selected = s; }
    function toggleSelect(n) { const s = Object.assign({}, selected); if (s[n]) delete s[n]; else s[n] = true; selected = s; }

    function open(name) {
        const p = pathOf(name);
        Quickshell.execDetached(name.endsWith(".desktop") ? ["gio", "launch", p] : ["gio", "open", p]);
    }
    function trash(names) {
        if (!names.length) return;
        Quickshell.execDetached(["gio", "trash", ...names.map(pathOf)]);
        Ui.toast("delete", names.length === 1 ? "Moved “" + names[0] + "” to the trash" : "Moved " + names.length + " items to the trash");
        selected = {};
    }
    function rename(oldName, newName) {
        renaming = "";
        newName = newName.trim().replace(/\//g, "-");
        if (!newName || newName === oldName) return;
        const saved = Object.assign({}, Settings.opts.desktopPositions || {});
        if (saved[oldName]) { saved[newName] = saved[oldName]; delete saved[oldName]; Settings.opts.desktopPositions = saved; }
        Quickshell.execDetached(["gio", "rename", pathOf(oldName), newName]);
        select([newName]);
    }
    // Create "New folder", "New folder 2", … then rename it in place.
    function create(kind) {
        const base = kind === "folder" ? "New folder" : "New document.txt";
        newProc.command = ["sh", "-c",
            "cd \"$1\" || exit 1; b=\"$2\"; n=\"$b\"; i=2; " +
            "while [ -e \"$n\" ]; do case \"$b\" in *.txt) n=\"${b%.txt} $i.txt\";; *) n=\"$b $i\";; esac; i=$((i+1)); done; " +
            (kind === "folder" ? "mkdir -- \"$n\"" : ": > \"$n\"") + " && printf %s \"$n\"",
            "sh", dir, base];
        newProc.running = true;
    }
    Process {
        id: newProc
        stdout: StdioCollector { onStreamFinished: if (text) { desk.pendingRename = text; relayout.restart(); } }
    }
    function copyPaths(names) { Quickshell.execDetached(["wl-copy", names.map(pathOf).join("\n")]); Ui.toast("content_copy", "Path copied"); }

    // ------------------------------------------------------------ icons for files
    readonly property var mimeIcons: ({
        pdf: "application-pdf", txt: "text-x-generic", md: "text-markdown", log: "text-x-log",
        html: "text-html", htm: "text-html", json: "application-json", xml: "text-xml",
        sh: "text-x-script", py: "text-x-python", js: "text-x-javascript", c: "text-x-csrc", rs: "text-rust",
        zip: "application-zip", gz: "application-x-gzip", xz: "application-x-xz", tar: "application-x-tar",
        "7z": "application-x-7z-compressed", rar: "application-x-rar", iso: "application-x-cd-image",
        mp3: "audio-x-generic", flac: "audio-x-generic", ogg: "audio-x-generic", wav: "audio-x-generic", m4a: "audio-x-generic",
        mp4: "video-x-generic", mkv: "video-x-generic", webm: "video-x-generic", mov: "video-x-generic",
        odt: "x-office-document", docx: "x-office-document", doc: "x-office-document",
        ods: "x-office-spreadsheet", xlsx: "x-office-spreadsheet", csv: "text-csv",
        odp: "x-office-presentation", pptx: "x-office-presentation",
        rpm: "application-x-rpm", flatpakref: "application-vnd.flatpak.ref", appimage: "application-x-executable"
    })
    readonly property var imageExt: ["png", "jpg", "jpeg", "webp", "gif", "svg", "bmp"]
    function iconFor(name, isDir, suffix) {
        if (isDir) {
            const special = { Documents: "folder-documents", Downloads: "folder-download", Music: "folder-music", Pictures: "folder-pictures", Videos: "folder-videos", Projects: "folder-development" };
            return Quickshell.iconPath(special[name] || "folder", "folder");
        }
        return Quickshell.iconPath(mimeIcons[(suffix || "").toLowerCase()] || "text-x-generic", "text-x-generic");
    }

    // ------------------------------------------------------------ surface
    Item {
        id: surface
        anchors.fill: parent
        focus: true

        Keys.onPressed: ev => {
            const sel = desk.selectedNames();
            if (desk.renaming) return;
            if (ev.key === Qt.Key_Delete) { desk.trash(sel); ev.accepted = true; }
            else if (ev.key === Qt.Key_F2 && sel.length === 1) { desk.renaming = sel[0]; ev.accepted = true; }
            else if ((ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) && sel.length) { sel.forEach(desk.open); ev.accepted = true; }
            else if (ev.key === Qt.Key_A && (ev.modifiers & Qt.ControlModifier)) { desk.select(Object.keys(desk.cells)); ev.accepted = true; }
            else if (ev.key === Qt.Key_Escape) { desk.selected = {}; ev.accepted = true; }
        }

        // Background: click to deselect, drag to rubber-band select, right-click menu.
        MouseArea {
            id: bg
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            property point origin
            property bool banding: false
            onPressed: m => {
                surface.forceActiveFocus();
                if (desk.renaming) desk.renaming = "";
                if (m.button === Qt.RightButton) { desk.selected = {}; desk.backgroundMenu(m.x, m.y); return; }
                origin = Qt.point(m.x, m.y);
                banding = desk.primary && Settings.opts.desktopIcons;
                if (!(m.modifiers & Qt.ControlModifier)) desk.selected = {};
            }
            onPositionChanged: m => {
                if (!banding) return;
                band.x = Math.min(origin.x, m.x); band.y = Math.min(origin.y, m.y);
                band.width = Math.abs(m.x - origin.x); band.height = Math.abs(m.y - origin.y);
                band.visible = band.width > 4 || band.height > 4;
                if (!band.visible) return;
                const hit = [];
                for (const n in desk.cells) {
                    const cx = desk.padX + desk.cells[n].c * desk.cellW, cy = desk.padY + desk.cells[n].r * desk.cellH;
                    if (cx + desk.cellW - 10 > band.x && cx + 10 < band.x + band.width && cy + desk.cellH - 10 > band.y && cy + 10 < band.y + band.height) hit.push(n);
                }
                desk.select(hit);
            }
            onReleased: { banding = false; band.visible = false; }
        }
        Rectangle {
            id: band
            visible: false
            color: Theme.alpha(Theme.accent, 0.14)
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.7)
            radius: 4
        }

        // Files dropped in from Files (or anywhere): move or copy them here.
        DropArea {
            anchors.fill: parent
            enabled: desk.primary && Settings.opts.desktopIcons
            keys: ["text/uri-list"]
            onDropped: drop => {
                const paths = drop.urls.map(u => decodeURIComponent(String(u).replace(/^file:\/\//, ""))).filter(p => p && !p.startsWith(desk.dir + "/"));
                if (!paths.length) return;
                const c = desk.cellAt(drop.x - desk.cellW / 2, drop.y - desk.cellH / 2);
                const saved = Object.assign({}, Settings.opts.desktopPositions || {});
                saved[paths[0].split("/").pop()] = { c: c.c, r: c.r };
                Settings.opts.desktopPositions = saved;
                const copy = drop.proposedAction === Qt.CopyAction;
                Quickshell.execDetached(["gio", copy ? "copy" : "move", ...paths, desk.dir + "/"]);
                drop.acceptProposedAction();
            }
        }

        // ---------------------------------------------------------- file icons
        Repeater {
            model: desk.primary && Settings.opts.desktopIcons ? files : 0

            Item {
                id: icon
                required property string fileName
                required property string filePath
                required property bool fileIsDir
                required property string fileSuffix
                // the real extension (the model can report everything after the first dot)
                readonly property string ext: fileIsDir ? "" : (fileName.includes(".") ? fileName.split(".").pop().toLowerCase() : "")
                required property int index
                readonly property var cell: desk.cells[fileName] ?? null
                readonly property bool sel: !!desk.selected[fileName]
                readonly property bool dragging: area.drag.active
                readonly property bool isImage: !fileIsDir && desk.imageExt.includes(ext)
                readonly property bool isLauncher: !fileIsDir && ext === "desktop"
                property string launcherName: ""
                property string launcherIcon: ""

                visible: !!cell
                width: desk.cellW; height: desk.cellH
                property real homeX: cell ? desk.padX + cell.c * desk.cellW : 0
                property real homeY: cell ? desk.padY + cell.r * desk.cellH : 0
                x: homeX; y: homeY
                Behavior on x { enabled: !icon.dragging; NumberAnimation { duration: Theme.motion(260); easing.type: Easing.OutCubic } }
                Behavior on y { enabled: !icon.dragging; NumberAnimation { duration: Theme.motion(260); easing.type: Easing.OutCubic } }
                z: icon.dragging ? 50 : sel ? 2 : 1

                // pop in when a file appears
                scale: shown ? (icon.dragging ? 1.06 : 1) : 0.6
                opacity: shown ? (icon.dragging ? 0.85 : 1) : 0
                property bool shown: false
                Component.onCompleted: shown = true
                Behavior on scale { NumberAnimation { duration: Theme.motion(240); easing.type: Easing.OutBack } }
                Behavior on opacity { NumberAnimation { duration: Theme.motion(180) } }

                // .desktop launchers show the app's own name and icon
                FileView {
                    path: icon.isLauncher ? icon.filePath : ""
                    printErrors: false
                    onLoaded: {
                        const t = text();
                        icon.launcherName = (t.match(/^Name=(.*)$/m) || [, ""])[1];
                        icon.launcherIcon = (t.match(/^Icon=(.*)$/m) || [, ""])[1];
                    }
                }

                Rectangle {
                    id: hoverBg
                    anchors { fill: parent; margins: 3 }
                    radius: Theme.rMd
                    color: icon.sel ? Theme.alpha(Theme.accent, 0.22) : area.containsMouse ? Theme.alpha(desk.ink, 0.08) : "transparent"
                    border.width: icon.sel ? 1 : 0
                    border.color: Theme.alpha(Theme.accent, 0.55)
                    Behavior on color { ColorAnimation { duration: Theme.motion(120) } }
                }

                Item {
                    id: art
                    width: 56; height: 56
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 8 }
                    // thumbnails for pictures, icons for everything else
                    Rectangle {
                        visible: icon.isImage
                        anchors.centerIn: parent
                        width: thumb.paintedWidth + 6; height: thumb.paintedHeight + 6
                        radius: 4; color: "white"
                        layer.enabled: true
                        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.5; shadowOpacity: 0.45; shadowVerticalOffset: 2 }
                        Image {
                            id: thumb
                            anchors.centerIn: parent
                            width: 50; height: 50
                            source: icon.isImage ? "file://" + icon.filePath : ""
                            sourceSize: Qt.size(100, 100)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                    }
                    IconImage {
                        visible: !icon.isImage
                        anchors.fill: parent
                        source: icon.isLauncher && icon.launcherIcon
                            ? (icon.launcherIcon.startsWith("/") ? "file://" + icon.launcherIcon : Quickshell.iconPath(icon.launcherIcon, "application-x-executable"))
                            : desk.iconFor(icon.fileName, icon.fileIsDir, icon.ext)
                        layer.enabled: true
                        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.4; shadowOpacity: 0.35; shadowVerticalOffset: 2 }
                    }
                }

                Text {
                    id: label
                    visible: desk.renaming !== icon.fileName
                    anchors { top: art.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter }
                    width: parent.width - 10
                    horizontalAlignment: Text.AlignHCenter
                    text: icon.isLauncher && icon.launcherName ? icon.launcherName : icon.fileName
                    color: desk.ink
                    font.family: "Inter"
                    font.pixelSize: 12
                    font.weight: icon.sel ? Font.DemiBold : Font.Medium
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    maximumLineCount: icon.sel ? 4 : 2
                    elide: Text.ElideRight
                    style: Text.Outline
                    styleColor: Theme.alpha(desk.shadow, 0.35)
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: desk.shadow; shadowBlur: 0.35; shadowOpacity: 0.9; shadowVerticalOffset: 1 }
                }

                // in-place rename
                Rectangle {
                    visible: desk.renaming === icon.fileName
                    anchors { top: art.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
                    width: desk.cellW + 40; height: Math.max(26, input.contentHeight + 10)
                    radius: 6
                    color: Theme.elev
                    border.width: 1; border.color: Theme.accent
                    z: 10
                    TextInput {
                        id: input
                        anchors { fill: parent; margins: 5 }
                        horizontalAlignment: TextInput.AlignHCenter
                        color: Theme.text
                        font.family: "Inter"; font.pixelSize: 12
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.accentInk
                        wrapMode: TextInput.WrapAnywhere
                        onVisibleChanged: if (visible) {
                            text = icon.fileName;
                            forceActiveFocus();
                            const dot = icon.fileIsDir ? -1 : text.lastIndexOf(".");
                            select(0, dot > 0 ? dot : text.length);
                        }
                        Keys.onReturnPressed: desk.rename(icon.fileName, text)
                        Keys.onEnterPressed: desk.rename(icon.fileName, text)
                        Keys.onEscapePressed: { desk.renaming = ""; surface.forceActiveFocus(); }
                        onActiveFocusChanged: if (!activeFocus && desk.renaming === icon.fileName) desk.rename(icon.fileName, text)
                    }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                    drag.target: icon
                    drag.threshold: 6
                    property bool moved: false
                    onPressed: m => {
                        surface.forceActiveFocus();
                        moved = false;
                        if (m.button === Qt.RightButton) {
                            if (!icon.sel) desk.select([icon.fileName]);
                            desk.fileMenu(icon.x + m.x, icon.y + m.y);
                            return;
                        }
                        if (m.modifiers & Qt.ControlModifier) desk.toggleSelect(icon.fileName);
                        else if (!icon.sel) desk.select([icon.fileName]);
                    }
                    onPositionChanged: if (drag.active) moved = true
                    onReleased: {
                        if (!moved) return;
                        const c = desk.cellAt(icon.x, icon.y);
                        icon.x = Qt.binding(() => icon.homeX);
                        icon.y = Qt.binding(() => icon.homeY);
                        desk.place(icon.fileName, c.c, c.r);
                    }
                    onDoubleClicked: m => { if (m.button === Qt.LeftButton) desk.open(icon.fileName); }
                }
            }
        }

        // ---------------------------------------------------------- widgets
        ColumnLayout {
            anchors { top: parent.top; right: parent.right; topMargin: 34; rightMargin: 44 }
            spacing: 22
            width: 340

            // Clock
            ColumnLayout {
                visible: Settings.opts.widgetClock
                Layout.alignment: Qt.AlignRight
                spacing: -4
                SystemClock { id: clock; precision: SystemClock.Minutes }
                Text {
                    Layout.alignment: Qt.AlignRight
                    text: Qt.formatDateTime(clock.date, Settings.opts.clock24 ? "HH:mm" : "h:mm")
                    color: desk.ink
                    font.family: "Inter Display"; font.pixelSize: 92; font.weight: Font.Light
                    font.features: ({ "tnum": 1 })
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: desk.shadow; shadowBlur: 0.8; shadowOpacity: 0.5 }
                }
                Text {
                    Layout.alignment: Qt.AlignRight
                    text: Qt.formatDateTime(clock.date, "dddd, MMMM d")
                    color: Theme.alpha(desk.ink, 0.85)
                    font.family: "Inter"; font.pixelSize: 17; font.weight: Font.Medium
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: desk.shadow; shadowBlur: 0.6; shadowOpacity: 0.6 }
                }
            }

            // Now playing
            Rectangle {
                id: media
                visible: Settings.opts.widgetMedia && Media.hasPlayer
                Layout.alignment: Qt.AlignRight
                Layout.preferredWidth: 340
                implicitHeight: 96
                radius: Theme.rLg
                color: Theme.alpha(Theme.elev, 0.72)
                border.width: 1; border.color: Theme.borderSoft
                readonly property var p: Media.player
                RowLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 12
                    Rectangle {
                        implicitWidth: 72; implicitHeight: 72; radius: Theme.rMd
                        color: Theme.accentSoft
                        clip: true
                        Icon { anchors.centerIn: parent; name: "music_note"; size: 30; color: Theme.accent; visible: art2.status !== Image.Ready }
                        Image { id: art2; anchors.fill: parent; source: media.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(144, 144) }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label { Layout.fillWidth: true; text: media.p?.trackTitle ?? ""; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Label { Layout.fillWidth: true; text: media.p?.trackArtist || media.p?.identity || ""; dim: true; font.pixelSize: 12; elide: Text.ElideRight }
                        RowLayout {
                            spacing: 2
                            IconButton { icon: "skip_previous"; iconSize: 20; enabled: media.p?.canGoPrevious ?? false; onClicked: media.p.previous() }
                            IconButton { icon: media.p?.isPlaying ? "pause" : "play_arrow"; iconSize: 22; active: true; onClicked: Media.toggle() }
                            IconButton { icon: "skip_next"; iconSize: 20; enabled: media.p?.canGoNext ?? false; onClicked: media.p.next() }
                            Item { Layout.fillWidth: true }
                            Label { role: "mono"; dim: true; font.pixelSize: 10; visible: (media.p?.lengthSupported ?? false) && media.p.length > 0; text: Media.time(media.p?.position) + " / " + Media.time(media.p?.length) }
                        }
                    }
                }
            }

            DeskWeather { visible: Settings.opts.widgetWeather; Layout.alignment: Qt.AlignRight; Layout.preferredWidth: 340 }
            Loader { active: Settings.opts.widgetStats; visible: active; Layout.alignment: Qt.AlignRight; Layout.preferredWidth: 340; sourceComponent: Component { DeskStats {} } }
            DeskCalendar { visible: Settings.opts.widgetCalendar; Layout.alignment: Qt.AlignRight; Layout.preferredWidth: 340 }
            DeskNotes { visible: Settings.opts.widgetNotes; Layout.alignment: Qt.AlignRight; Layout.preferredWidth: 340 }
        }

        ContextMenu { id: menu }
    }

    function backgroundMenu(x, y) {
        const files_ = desk.primary && Settings.opts.desktopIcons;
        menu.show(x, y, [
            { icon: "create_new_folder", label: "New folder", enabled: files_, action: () => desk.create("folder") },
            { icon: "note_add", label: "New document", enabled: files_, action: () => desk.create("text") },
            { separator: true },
            { icon: "folder_open", label: "Open Desktop in Files", action: () => Quickshell.execDetached(["gio", "open", desk.dir]) },
            { icon: "terminal", label: "Open terminal here", action: () => Quickshell.execDetached(["solace-terminal", "--directory", desk.dir]) },
            { separator: true },
            { icon: "wallpaper", label: "Change wallpaper…", action: () => { Ui.closeAll(); Ui.settingsPage = "appearance"; Ui.settingsOpen = true; } },
            { icon: Theme.isDay ? "dark_mode" : "light_mode", label: Theme.isDay ? "Switch to night" : "Switch to day", hint: "Super+P", action: () => Ui.togglePhase() },
            { icon: "desktop_windows", label: "Display settings", action: () => { Ui.closeAll(); Ui.settingsPage = "displays"; Ui.settingsOpen = true; } },
            { icon: "tune", label: "Desktop settings", action: () => { Ui.closeAll(); Ui.settingsPage = "desktop"; Ui.settingsOpen = true; } }
        ]);
    }
    function fileMenu(x, y) {
        const sel = selectedNames();
        const one = sel.length === 1;
        menu.show(x, y, [
            { icon: "open_in_new", label: one ? "Open" : "Open " + sel.length + " items", hint: "Enter", action: () => sel.forEach(open) },
            { icon: "folder_open", label: "Show in Files", enabled: one, action: () => Quickshell.execDetached(["nautilus", "--select", pathOf(sel[0])]) },
            { separator: true },
            { icon: "edit", label: "Rename", hint: "F2", enabled: one, action: () => desk.renaming = sel[0] },
            { icon: "content_copy", label: "Copy path", action: () => copyPaths(sel) },
            { separator: true },
            { icon: "delete", label: "Move to trash", hint: "Del", danger: true, action: () => trash(sel) }
        ]);
    }
}
