import QtQuick
import QtQuick.Layouts
import qs.services

// Icon + thick rounded slider. value is 0..1.
RowLayout {
    id: root
    property string icon: ""
    property real value: 0
    signal moved(real value)
    signal iconClicked()
    spacing: 10

    IconButton {
        icon: root.icon
        onClicked: root.iconClicked()
    }

    Item {
        id: track
        Layout.fillWidth: true
        implicitHeight: 28

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Theme.elev2
            border.width: 1
            border.color: Theme.borderSoft
        }
        Rectangle {
            height: parent.height
            width: Math.max(height, parent.width * Math.max(0, Math.min(1, root.value)))
            radius: height / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.accent }
                GradientStop { position: 1; color: Theme.mix(Theme.accent, Theme.accent2, 0.45) }
            }
            Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: Theme.motion(120) } }
        }
        MouseArea {
            id: drag
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function emitAt(x) { root.moved(Math.max(0, Math.min(1, x / width))); }
            onPressed: m => emitAt(m.x)
            onPositionChanged: m => { if (pressed) emitAt(m.x); }
            onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
}
