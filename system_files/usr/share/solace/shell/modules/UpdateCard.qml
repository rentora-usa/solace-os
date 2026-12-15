import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// A small floating card under the bar while an update downloads.
LazyLoader {
    active: Updates.active && !Updates.cardHidden && !Ui.settingsOpen

    PanelWindow {
        id: win
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-update"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; right: true }
        margins { top: 46; right: 10 }
        implicitWidth: 340
        implicitHeight: 92
        color: "transparent"

        Surface {
            id: card
            anchors.fill: parent
            radius: Theme.rMd
            property bool shown: false
            Component.onCompleted: shown = true
            opacity: shown ? 1 : 0
            transform: Translate { y: card.shown ? 0 : -10; Behavior on y { NumberAnimation { duration: Theme.motion(260); easing.type: Easing.OutCubic } } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(200) } }

            ColumnLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 8
                RowLayout {
                    spacing: 10
                    Icon { name: "downloading"; size: 20; color: Theme.accent }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Label { text: Updates.phase + (Updates.version ? " Solace " + Updates.version : " update"); font.weight: Font.DemiBold }
                        Label {
                            dim: true; font.pixelSize: 11
                            text: Updates.bytesTotal > 0
                                ? Updates.size(Updates.bytes) + " of " + Updates.size(Updates.bytesTotal) + " · " + Math.round(Updates.fraction * 100) + "%"
                                : "You can keep working. Solace never restarts on its own."
                        }
                    }
                    IconButton { icon: "close"; iconSize: 16; onClicked: Updates.cardHidden = true }
                }
                ProgressLine { Layout.fillWidth: true; value: Updates.fraction }
            }
            MouseArea {
                anchors.fill: parent; z: -1
                cursorShape: Qt.PointingHandCursor
                onClicked: { Ui.closeAll(); Ui.settingsPage = "system"; Ui.settingsOpen = true; }
            }
        }
    }
}
