import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services
import qs.widgets

// Floating dock: pinned apps, then running ones, with live indicators.
PanelWindow {
    id: dock
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "solace-dock"
    WlrLayershell.layer: WlrLayer.Top
    anchors { bottom: true; left: true; right: true }
    implicitHeight: 76
    exclusiveZone: 68
    color: "transparent"
    // Only the dock itself takes input; the strip around it passes clicks through.
    mask: Region { item: plate }

    // ------------------------------------------------------------ model
    // Apps that changed their ID upstream; keeps pins saved under the old name working.
    readonly property var renamed: ({ "firefox": "org.mozilla.firefox" })
    function entryFor(id) {
        const real = renamed[id] ?? id;
        return DesktopEntries.byId(real) ?? DesktopEntries.heuristicLookup(real);
    }
    readonly property var items: {
        const out = [];
        const seen = {};
        for (const id of Settings.opts.pinned) {
            const e = entryFor(id);
            if (!e) continue;
            seen[e.id] = true;
            out.push({ entry: e, pinned: true });
        }
        for (const w of Niri.windows) {
            if (!w.app_id) continue;
            const e = entryFor(w.app_id);
            const key = e ? e.id : w.app_id;
            if (seen[key]) continue;
            seen[key] = true;
            out.push({ entry: e, appId: w.app_id, pinned: false });
        }
        return out;
    }
    function windowsFor(item) {
        return Niri.windows.filter(w => {
            if (!w.app_id) return false;
            if (item.appId) return w.app_id === item.appId;
            const e = entryFor(w.app_id);
            return e && item.entry && e.id === item.entry.id;
        });
    }

    // ------------------------------------------------------------ view
    Surface {
        id: plate
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        implicitWidth: row.implicitWidth + 16
        implicitHeight: 56
        radius: Theme.rLg
        color: Theme.alpha(Theme.elev, 0.86)

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6

            Repeater {
                model: dock.items
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property var wins: dock.windowsFor(modelData)
                    readonly property bool running: wins.length > 0
                    readonly property bool focused: wins.some(w => w.id === Niri.focusedWindowId)
                    readonly property bool hovered: cellMouse.containsMouse

                    implicitWidth: 44
                    implicitHeight: 44

                    // Separator between pinned and running-only apps.
                    Rectangle {
                        visible: !cell.modelData.pinned && cell.index > 0 && dock.items[cell.index - 1].pinned
                        width: 1; height: 26
                        anchors { right: parent.left; rightMargin: 3; verticalCenter: parent.verticalCenter }
                        color: Theme.border
                    }

                    Rectangle {
                        id: tile
                        anchors.centerIn: parent
                        width: 44; height: 44
                        radius: Theme.rMd - 2
                        // The site's .ml-app tile: an accent wash fading into elev2.
                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0; color: cell.focused ? Theme.alpha(Theme.accent, 0.28) : cell.hovered ? Theme.accentSoft : "transparent" }
                            GradientStop { position: 1; color: cell.hovered || cell.focused ? Theme.elev2 : "transparent" }
                        }
                        transform: Translate { y: cell.hovered ? -6 : 0; Behavior on y { NumberAnimation { duration: Theme.motion(220); easing.type: Easing.OutBack; easing.overshoot: 1.6 } } }
                        // gentle magnification under the pointer
                        scale: cell.hovered ? 1.14 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.motion(220); easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                        // launch bounce
                        property alias bounceAnim: bounce
                        SequentialAnimation {
                            id: bounce
                            loops: 2
                            NumberAnimation { target: bounceT; property: "y"; to: -14; duration: Theme.motion(220); easing.type: Easing.OutQuad }
                            NumberAnimation { target: bounceT; property: "y"; to: 0; duration: Theme.motion(260); easing.type: Easing.OutBounce }
                        }

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 32
                            transform: Translate { id: bounceT }
                            source: Quickshell.iconPath(cell.modelData.entry?.icon ?? cell.modelData.appId ?? "", "application-x-executable")
                            scale: cellMouse.pressed ? 0.9 : 1
                            Behavior on scale { NumberAnimation { duration: Theme.motion(100) } }
                        }
                    }

                    // Running indicator: a dot, stretched into a dash when focused.
                    Rectangle {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 1 }
                        visible: cell.running
                        height: 4; radius: 2
                        width: cell.focused ? 14 : 4
                        color: cell.focused ? Theme.accent : Theme.dim
                        Behavior on width { NumberAnimation { duration: Theme.motion(180) } }
                    }

                    // Tooltip
                    Rectangle {
                        visible: cell.hovered
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: 12 }
                        width: tipText.implicitWidth + 16; height: 24
                        radius: Theme.rXs
                        color: Theme.elev2
                        border.width: 1; border.color: Theme.border
                        Label {
                            id: tipText
                            anchors.centerIn: parent
                            text: cell.modelData.entry?.name ?? cell.modelData.appId ?? ""
                            font.pixelSize: 12
                        }
                    }

                    MouseArea {
                        id: cellMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: m => {
                            const e = cell.modelData.entry;
                            if (m.button === Qt.MiddleButton || !cell.running) {
                                if (e) { e.execute(); tile.bounceAnim.restart(); }
                                return;
                            }
                            // Cycle through this app's windows on repeated clicks.
                            const ws = cell.wins;
                            const i = ws.findIndex(w => w.id === Niri.focusedWindowId);
                            Niri.focusWindow(ws[(i + 1) % ws.length].id);
                        }
                    }
                }
            }
        }
    }
}
