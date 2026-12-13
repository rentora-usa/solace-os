import QtQuick
import qs.services

// Round-cornered icon button with hover wash and press feedback.
Rectangle {
    id: root
    property string icon: ""
    property int iconSize: 18
    property bool active: false
    property string tooltip: ""
    property color iconColor: active ? Theme.accentInk : Theme.text
    signal clicked(var mouse)

    implicitWidth: 32
    implicitHeight: 32
    radius: Theme.rSm
    color: active ? Theme.accent : mouse.containsMouse ? Theme.alpha(Theme.text, 0.07) : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.motion(120) } }

    scale: mouse.pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: Theme.motion(90) } }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: root.iconSize
        color: root.iconColor
        fill: root.active ? 1 : 0
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => root.clicked(m)
    }
}
