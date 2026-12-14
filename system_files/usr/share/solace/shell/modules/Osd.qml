import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// On-screen pill for volume changes and short shell messages.
PanelWindow {
    id: win
    screen: Niri.focusedScreen()
    visible: shown || pill.opacity > 0
    WlrLayershell.namespace: "solace-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true }
    margins { bottom: 96 }
    implicitWidth: 340
    implicitHeight: 64
    color: "transparent"
    mask: Region {}

    property bool shown: false
    property string icon: ""
    property string message: ""
    property real value: -1   // 0..1 shows a meter, -1 hides it

    function show(icon, message, value) {
        win.icon = icon;
        win.message = message;
        win.value = value;
        shown = true;
        hideTimer.restart();
    }
    Timer { id: hideTimer; interval: 1600; onTriggered: win.shown = false }

    Connections {
        target: Ui
        function onToast(icon, message) { win.show(icon, message, -1); }
    }
    // Volume: only react after startup so the OSD doesn't flash on login.
    property bool armed: false
    Timer { interval: 2500; running: true; onTriggered: win.armed = true }
    Connections {
        target: Hardware
        function onVolumeChanged() { if (win.armed) win.show(Hardware.volumeIcon, "", Hardware.volume); }
        function onMutedChanged() { if (win.armed) win.show(Hardware.volumeIcon, Hardware.muted ? "Muted" : "", Hardware.muted ? -1 : Hardware.volume); }
    }

    Surface {
        id: pill
        anchors.centerIn: parent
        width: row.implicitWidth + 32
        height: 46
        radius: 23
        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: Theme.motion(160) } }
        Behavior on scale { NumberAnimation { duration: Theme.motion(160); easing.type: Easing.OutCubic } }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 12
            Icon { name: win.icon; size: 20; fill: 1; color: Theme.accent }
            Label { visible: win.message.length > 0; text: win.message; font.weight: Font.Medium }
            Rectangle {
                visible: win.value >= 0
                implicitWidth: 180; implicitHeight: 6; radius: 3
                color: Theme.elev2
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, win.value))
                    height: parent.height; radius: 3
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.motion(90) } }
                }
            }
            Label {
                visible: win.value >= 0
                text: Math.round(win.value * 100)
                role: "mono"; font.pixelSize: 12; dim: true
                Layout.preferredWidth: 26
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
