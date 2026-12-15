import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// Transient notification popups, top-right on the focused screen.
PanelWindow {
    id: win
    screen: Niri.focusedScreen()
    visible: Notifs.popups.length > 0 && !Ui.controlOpen
    WlrLayershell.namespace: "solace-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Normal
    anchors { top: true; right: true }
    margins { top: 10; right: 10 }
    implicitWidth: 380
    implicitHeight: stack.implicitHeight + 24
    color: "transparent"

    ColumnLayout {
        id: stack
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 10

        Repeater {
            model: Notifs.popups
            delegate: Item {
                id: slot
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: card.implicitHeight

                NotificationCard {
                    id: card
                    notif: slot.modelData
                    compact: true
                    width: parent.width
                    x: shown ? 0 : 60
                    opacity: shown ? 1 : 0
                    scale: shown ? 1 : 0.96
                    Behavior on scale { NumberAnimation { duration: Theme.motion(320); easing.type: Easing.OutBack } }
                    property bool shown: false
                    Component.onCompleted: shown = true
                    Behavior on x { NumberAnimation { duration: Theme.motion(380); easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
                    Behavior on opacity { NumberAnimation { duration: Theme.motion(200) } }
                    onCloseRequested: slot.modelData.dismiss()
                }

                // Hover pauses the timeout.
                HoverHandler { id: hover }
                Timer {
                    interval: slot.modelData.urgency === 2 ? 15000 : (slot.modelData.expireTimeout > 0 ? slot.modelData.expireTimeout * 1000 : 5500)
                    running: !hover.hovered
                    onTriggered: Notifs.dismissPopup(slot.modelData)
                }
                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    onTapped: {
                        const def = (slot.modelData.actions || []).find(a => a.identifier === "default");
                        if (def) def.invoke();
                        Notifs.dismissPopup(slot.modelData);
                    }
                }
            }
        }
    }
}
