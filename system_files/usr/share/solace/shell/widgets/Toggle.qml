import QtQuick
import qs.services

// Pill switch, as on the Solace site's settings mockups.
Item {
    id: root
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 44
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.elev2
        border.width: 1
        border.color: root.checked ? "transparent" : Theme.border
        Behavior on color { ColorAnimation { duration: Theme.motion(160) } }

        Rectangle {
            width: 18; height: 18; radius: 9
            y: 3
            x: root.checked ? parent.width - width - 3 : 3
            color: root.checked ? Theme.accentInk : Theme.dim
            Behavior on x { NumberAnimation { duration: Theme.motion(180); easing.type: Easing.OutCubic } }
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
