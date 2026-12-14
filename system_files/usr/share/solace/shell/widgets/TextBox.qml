import QtQuick
import qs.services

// Single-line text field in Solace style.
Rectangle {
    id: box
    property alias text: input.text
    property string placeholder: ""
    property bool password: false
    property string icon: ""
    signal accepted()
    function focusInput() { input.forceActiveFocus(); }
    implicitWidth: 240
    implicitHeight: 36
    radius: Theme.rSm
    color: Theme.elev
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : Theme.border
    Icon { id: ic; visible: box.icon.length > 0; name: box.icon; size: 16; color: Theme.dim; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } }
    TextInput {
        id: input
        anchors { left: box.icon.length > 0 ? ic.right : parent.left; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        color: Theme.text
        selectionColor: Theme.accentSoft
        selectedTextColor: Theme.text
        font.family: Theme.fontSans
        font.pixelSize: 13
        clip: true
        echoMode: box.password ? TextInput.Password : TextInput.Normal
        onAccepted: box.accepted()
        Text {
            visible: input.text.length === 0
            text: box.placeholder
            color: Theme.dim
            font: input.font
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
