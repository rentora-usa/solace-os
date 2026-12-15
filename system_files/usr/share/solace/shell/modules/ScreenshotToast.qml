import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.widgets

// After a screenshot (Print, Super+Shift+S), a preview card slides in with
// Edit (annotate), Open, Show in Files and Delete. niri already copied it.
Scope {
    id: root
    readonly property string dir: Quickshell.env("HOME") + "/Pictures/Screenshots"
    property bool dirReady: false
    Process { running: true; command: ["mkdir", "-p", root.dir]; onExited: root.dirReady = true }
    property string latest: ""
    property bool open: false
    property int baseline: -1

    FolderListModel {
        id: shots
        folder: root.dirReady ? "file://" + root.dir : ""
        nameFilters: ["*.png", "*.jpg"]
        sortField: FolderListModel.Time
        showDirs: false
        onCountChanged: {
            console.warn("[solace-debug] shots count", count, "status", status, "baseline", root.baseline);
            if (status !== FolderListModel.Ready) return;
            if (root.baseline >= 0 && count > root.baseline) {
                root.latest = get(0, "filePath");
                root.open = true;
                hide.restart();
            }
            root.baseline = count;
        }
        onFolderChanged: console.warn("[solace-debug] shots folder", folder)
        onStatusChanged: if (status === FolderListModel.Ready && root.baseline < 0) root.baseline = count
    }
    property bool hovered: false
    Timer { id: hide; interval: 7000; onTriggered: if (!root.hovered) root.open = false }

    LazyLoader {
    active: root.open
    PanelWindow {
        id: win
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-screenshot"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        anchors { bottom: true; right: true }
        margins { bottom: 18; right: 18 }
        implicitWidth: 300
        implicitHeight: 250
        color: "transparent"

        Surface {
            id: card
            width: parent.width
            height: col.implicitHeight + 24
            anchors.bottom: parent.bottom
            radius: Theme.rLg
            property bool shown: false
            Component.onCompleted: shown = true
            opacity: shown ? 1 : 0
            transform: Translate { x: card.shown ? 0 : 40; Behavior on x { NumberAnimation { duration: Theme.motion(320); easing.type: Easing.OutBack; easing.overshoot: 0.8 } } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(220) } }
            MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; onContainsMouseChanged: { root.hovered = containsMouse; if (!containsMouse) hide.restart(); } }

            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                spacing: 10
                RowLayout {
                    Icon { name: "screenshot_region"; size: 16; color: Theme.accent }
                    Label { Layout.fillWidth: true; text: "Screenshot saved & copied"; font.pixelSize: 12; font.weight: Font.DemiBold }
                    IconButton { icon: "close"; iconSize: 14; onClicked: root.open = false }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 140
                    radius: Theme.rMd
                    color: Theme.alpha(Theme.text, 0.05)
                    clip: true
                    Image {
                        anchors { fill: parent; margins: 4 }
                        source: root.latest ? "file://" + root.latest : ""
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true; cache: false
                        sourceSize.width: 560
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["gio", "open", root.latest]); root.open = false; } }
                }
                RowLayout {
                    spacing: 6
                    SettingButton { text: "Edit"; icon: "draw"; primary: true; onClicked: { Quickshell.execDetached(["swappy", "-f", root.latest, "-o", root.latest]); root.open = false; } }
                    SettingButton { text: "Folder"; icon: "folder_open"; onClicked: { Quickshell.execDetached(["nautilus", "--select", root.latest]); root.open = false; } }
                    Item { Layout.fillWidth: true }
                    IconButton { icon: "delete"; iconColor: Theme.danger; onClicked: { Quickshell.execDetached(["gio", "trash", root.latest]); root.open = false; } }
                }
            }
        }
    }
    }
}
