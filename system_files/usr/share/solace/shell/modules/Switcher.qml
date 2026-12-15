import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services
import qs.widgets

// Alt+Tab: windows in most-recently-used order. Hold Alt, tap Tab to move on,
// let go to switch. Shift+Tab goes back, Esc cancels, Q closes a window.
Scope {
    id: root
    property bool open: false
    property int index: 0
    property var list: []
    property real lastStep: 0

    function step(d) {
        const now = Date.now();
        if (now - lastStep < 40) return;   // niri bind and key event for the same press
        lastStep = now;
        if (!open) {
            list = Niri.windowsByRecency;
            if (list.length === 0) return;
            index = list.length > 1 ? 1 : 0;
            if (d < 0) index = list.length - 1;
            open = true;
            return;
        }
        if (list.length) index = (index + d + list.length) % list.length;
    }
    function commit() {
        if (!open) return;
        const w = list[index];
        open = false;
        if (w) Niri.focusWindow(w.id);
    }
    function entry(w) {
        const id = w.app_id || "";
        return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
    }

    IpcHandler {
        target: "switcher"
        function next(): void { root.step(1); }
        function prev(): void { root.step(-1); }
        function cancel(): void { root.open = false; }
    }

    PanelWindow {
            id: win
            // Kept built while hidden: showing it is quick, so focus arrives
            // before a fast Alt+Tab lets go of Alt and the release is never missed.
            visible: root.open
            onVisibleChanged: if (visible) { card.forceActiveFocus(); }
            screen: Niri.focusedScreen()
            WlrLayershell.namespace: "solace-switcher"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"

            MouseArea { anchors.fill: parent; onClicked: root.open = false }

            Surface {
                id: card
                anchors.centerIn: parent
                width: Math.min(row.implicitWidth + 36, win.width - 80)
                height: 196
                radius: Theme.rLg
                focus: true
                readonly property bool shown: root.open
                Component.onCompleted: forceActiveFocus()
                opacity: shown ? 1 : 0
                scale: shown ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: Theme.motion(120) } }
                Behavior on scale { NumberAnimation { duration: Theme.motion(200); easing.type: Easing.OutCubic } }

                Keys.onPressed: ev => {
                    if (ev.key === Qt.Key_Tab) { root.step(1); ev.accepted = true; }
                    else if (ev.key === Qt.Key_Backtab) { root.step(-1); ev.accepted = true; }
                    else if (ev.key === Qt.Key_Right) { root.index = (root.index + 1) % root.list.length; ev.accepted = true; }
                    else if (ev.key === Qt.Key_Left) { root.index = (root.index - 1 + root.list.length) % root.list.length; ev.accepted = true; }
                    else if (ev.key === Qt.Key_Escape) { root.open = false; ev.accepted = true; }
                    else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { root.commit(); ev.accepted = true; }
                    else if (ev.key === Qt.Key_Q) {
                        const w = root.list[root.index];
                        if (w) { Niri.closeWindow(w.id); root.list = root.list.filter(x => x.id !== w.id); if (!root.list.length) root.open = false; else root.index = Math.min(root.index, root.list.length - 1); }
                        ev.accepted = true;
                    }
                }
                Keys.onReleased: ev => {
                    if (ev.key === Qt.Key_Alt || ev.key === Qt.Key_Meta || !(ev.modifiers & (Qt.AltModifier | Qt.MetaModifier))) root.commit();
                }

                MouseArea { anchors.fill: parent }

                Row {
                    id: row
                    anchors.centerIn: parent
                    spacing: 10
                    Repeater {
                        model: root.list
                        Item {
                            id: cell
                            required property var modelData
                            required property int index
                            readonly property bool sel: root.index === index
                            width: 128; height: 164
                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.rMd
                                color: cell.sel ? Theme.accentSoft : cm.containsMouse ? Theme.alpha(Theme.text, 0.05) : "transparent"
                                border.width: cell.sel ? 1 : 0
                                border.color: Theme.alpha(Theme.accent, 0.6)
                                Behavior on color { ColorAnimation { duration: Theme.motion(100) } }
                            }
                            IconImage {
                                id: ic
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 20 }
                                implicitSize: cell.sel ? 76 : 68
                                Behavior on implicitSize { NumberAnimation { duration: Theme.motion(160); easing.type: Easing.OutCubic } }
                                source: Quickshell.iconPath(root.entry(cell.modelData)?.icon ?? cell.modelData.app_id ?? "", "application-x-executable")
                            }
                            Label {
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 }
                                width: parent.width - 12
                                horizontalAlignment: Text.AlignHCenter
                                text: root.entry(cell.modelData)?.name ?? cell.modelData.app_id ?? "Window"
                                font.pixelSize: 12; font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Label {
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 }
                                width: parent.width - 12
                                horizontalAlignment: Text.AlignHCenter
                                text: cell.modelData.title ?? ""
                                dim: true; font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                id: cm
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.index = cell.index
                                onClicked: { root.index = cell.index; root.commit(); }
                            }
                        }
                    }
                }
            }
    }
}
