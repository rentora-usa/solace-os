import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// Super+Shift+R: confirm, then boot back into the previous snapshot.
LazyLoader {
    active: Ui.rollbackOpen

    PanelWindow {
        id: win
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        property string state_: "confirm" // confirm | working | done | failed
        Component.onCompleted: Snapshots.refresh()

        Connections {
            target: Snapshots
            function onFinished(what, ok) {
                if (what === "rollback") win.state_ = ok ? "done" : "failed";
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.scrim
            MouseArea { anchors.fill: parent; onClicked: if (win.state_ !== "working") Ui.rollbackOpen = false }
        }

        Surface {
            width: 460
            height: col.implicitHeight + 48
            anchors.centerIn: parent
            radius: Theme.rLg
            scale: shown ? 1 : 0.96
            opacity: shown ? 1 : 0
            property bool shown: false
            Component.onCompleted: shown = true
            Behavior on scale { NumberAnimation { duration: Theme.motion(200); easing.type: Easing.OutBack } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(160) } }
            focus: true
            Keys.onEscapePressed: if (win.state_ !== "working") Ui.rollbackOpen = false
            Keys.onReturnPressed: if (win.state_ === "confirm" && Snapshots.fallback) { win.state_ = "working"; Snapshots.rollback(); }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24 }
                spacing: 14

                Rectangle {
                    implicitWidth: 44; implicitHeight: 44; radius: 12
                    color: Theme.accentSoft
                    Icon {
                        anchors.centerIn: parent
                        name: win.state_ === "done" ? "check_circle" : win.state_ === "failed" ? "error" : "history"
                        size: 24; fill: 1
                        color: win.state_ === "failed" ? Theme.danger : Theme.accent
                        RotationAnimation on rotation { running: win.state_ === "working"; from: 360; to: 0; duration: 1200; loops: Animation.Infinite }
                    }
                }
                Label {
                    Layout.fillWidth: true
                    role: "display"; font.pixelSize: 21; font.weight: Font.Bold
                    text: win.state_ === "done" ? "Rollback ready"
                        : win.state_ === "failed" ? "Rollback didn't go through"
                        : !Snapshots.fallback ? "Nothing to roll back to"
                        : "Roll back to snapshot " + Snapshots.snapNo(Snapshots.fallback) + "?"
                }
                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap; elide: Text.ElideNone
                    dim: true
                    text: win.state_ === "done" ? "Restart to boot into snapshot " + Snapshots.snapNo(Snapshots.fallback) + ". Your files and settings in /home aren't touched, and you can roll forward the same way."
                        : win.state_ === "failed" ? "Authentication was cancelled or bootc reported an error. Nothing changed."
                        : !Snapshots.fallback ? "This is the only snapshot on this machine so far. After your next update, the current one stays here as a fallback."
                        : "You're on snapshot " + Snapshots.snapNo(Snapshots.booted) + ". Solace will set snapshot " + Snapshots.snapNo(Snapshots.fallback)
                          + " (" + Snapshots.when(Snapshots.fallback) + ") to boot next. Your home folder is unaffected."
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    spacing: 8
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        visible: win.state_ !== "working"
                        implicitWidth: cl.implicitWidth + 26; implicitHeight: 36; radius: Theme.rSm
                        color: cm.containsMouse ? Theme.elev2 : "transparent"
                        border.width: 1; border.color: Theme.border
                        Label { id: cl; anchors.centerIn: parent; text: win.state_ === "done" ? "Later" : "Cancel"; font.family: Theme.fontDisplay; font.weight: Font.DemiBold }
                        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.rollbackOpen = false }
                    }
                    Rectangle {
                        visible: (win.state_ === "confirm" && !!Snapshots.fallback) || win.state_ === "done" || win.state_ === "working"
                        implicitWidth: pl.implicitWidth + 26; implicitHeight: 36; radius: Theme.rSm
                        color: Theme.accent
                        opacity: win.state_ === "working" ? 0.6 : 1
                        Label {
                            id: pl; anchors.centerIn: parent
                            text: win.state_ === "done" ? "Restart now" : win.state_ === "working" ? "Rolling back…" : "Roll back"
                            color: Theme.accentInk; font.family: Theme.fontDisplay; font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (win.state_ === "done") Snapshots.reboot();
                                else if (win.state_ === "confirm") { win.state_ = "working"; Snapshots.rollback(); }
                            }
                        }
                    }
                }
            }
        }
    }
}
