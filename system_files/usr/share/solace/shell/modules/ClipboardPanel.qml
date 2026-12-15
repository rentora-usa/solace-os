import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// Super+V: clipboard history. Type to filter, Enter to copy back, Del to forget.
LazyLoader {
    active: Ui.clipboardOpen

    PanelWindow {
        id: win
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        Component.onCompleted: Clipboard.refresh()
        readonly property var shown: {
            const q = search.text.trim().toLowerCase();
            return q ? Clipboard.entries.filter(e => !e.image && e.text.toLowerCase().includes(q)) : Clipboard.entries;
        }
        property int current: 0
        onShownChanged: current = 0

        function pick(e) {
            if (!e) return;
            Clipboard.use(e);
            Ui.clipboardOpen = false;
            Ui.toast("content_paste", "Copied. Paste with Ctrl+V");
        }

        MouseArea { anchors.fill: parent; onClicked: Ui.clipboardOpen = false }

        Surface {
            id: card
            width: 560
            height: Math.min(560, win.height - 160)
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: shown ? 120 : 104 }
            radius: Theme.rLg
            property bool shown: false
            Component.onCompleted: shown = true
            opacity: shown ? 1 : 0
            Behavior on anchors.topMargin { NumberAnimation { duration: Theme.motion(260); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(180) } }
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 10

                RowLayout {
                    spacing: 10
                    TextBox {
                        id: search
                        Layout.fillWidth: true
                        icon: "content_paste_search"
                        placeholder: Clipboard.enabled ? "Search clipboard history…" : "Clipboard history is off"
                        Component.onCompleted: focusInput()
                        Keys.onDownPressed: win.current = Math.min(win.current + 1, win.shown.length - 1)
                        Keys.onUpPressed: win.current = Math.max(win.current - 1, 0)
                        Keys.onEscapePressed: Ui.clipboardOpen = false
                        Keys.onPressed: ev => {
                            if (ev.key === Qt.Key_Delete && win.shown[win.current]) { Clipboard.remove(win.shown[win.current]); ev.accepted = true; }
                        }
                        onAccepted: win.pick(win.shown[win.current])
                    }
                    SettingButton { text: "Clear"; visible: Clipboard.entries.length > 0; onClicked: Clipboard.clear() }
                }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: win.shown
                    currentIndex: win.current
                    highlightMoveDuration: Theme.motion(120)
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: modelData.image ? 96 : Math.min(84, txt.implicitHeight + 22)
                        radius: Theme.rMd
                        color: index === win.current ? Theme.accentSoft : rm.containsMouse ? Theme.alpha(Theme.text, 0.05) : Theme.alpha(Theme.elev2, 0.5)
                        border.width: index === win.current ? 1 : 0
                        border.color: Theme.alpha(Theme.accent, 0.5)
                        // entrance
                        opacity: 0
                        Component.onCompleted: { opacity = 1; if (modelData.image) { Clipboard.decodeImage(modelData); loadLater.start(); } }
                        Behavior on opacity { NumberAnimation { duration: Theme.motion(140 + Math.min(row.index, 8) * 30) } }

                        Timer { id: loadLater; interval: 350; onTriggered: img.source = "file://" + Clipboard.previewPath(row.modelData) }
                        RowLayout {
                            anchors { fill: parent; margins: 11; leftMargin: 14 }
                            spacing: 12
                            Image {
                                id: img
                                visible: row.modelData.image
                                Layout.preferredWidth: 110; Layout.fillHeight: true
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true; cache: false
                                sourceSize.height: 148
                            }
                            Label {
                                id: txt
                                Layout.fillWidth: true
                                text: row.modelData.image ? "Image" + (row.modelData.dims ? " · " + row.modelData.dims : "") : row.modelData.text
                                dim: row.modelData.image
                                font.pixelSize: 13
                                wrapMode: Text.WrapAnywhere
                                maximumLineCount: 3
                                elide: Text.ElideRight
                            }
                            IconButton { icon: "close"; iconSize: 15; visible: rm.containsMouse; onClicked: Clipboard.remove(row.modelData) }
                        }
                        MouseArea {
                            id: rm
                            anchors.fill: parent; z: -1
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.pick(row.modelData)
                            onEntered: win.current = row.index
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: win.shown.length === 0
                        spacing: 8
                        Icon { Layout.alignment: Qt.AlignHCenter; name: "content_paste_off"; size: 34; color: Theme.alpha(Theme.dim, 0.6) }
                        Label { Layout.alignment: Qt.AlignHCenter; dim: true; text: !Clipboard.enabled ? "Turn it on in Settings → Desktop." : search.text ? "No matches" : "Copy something and it shows up here" }
                    }
                }
                RowLayout {
                    Label { role: "mono"; dim: true; font.pixelSize: 10; text: "↑↓ choose   ⏎ copy   del forget   esc close" }
                    Item { Layout.fillWidth: true }
                    Label { role: "mono"; dim: true; font.pixelSize: 10; text: Clipboard.entries.length + " items" }
                }
            }
        }
    }
}
