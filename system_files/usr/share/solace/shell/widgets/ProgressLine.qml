import QtQuick
import qs.services

// A thin amber→teal progress line. value < 0 shows an indeterminate sweep.
Rectangle {
    id: line
    property real value: -1
    implicitHeight: 6
    radius: height / 2
    color: Theme.alpha(Theme.text, 0.08)
    clip: true

    Rectangle {
        visible: line.value >= 0
        height: parent.height; radius: parent.radius
        width: Math.max(height, parent.width * Math.max(0, Math.min(1, line.value)))
        Behavior on width { NumberAnimation { duration: Theme.motion(400); easing.type: Easing.OutCubic } }
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.accent }
            GradientStop { position: 1; color: Theme.accent2 }
        }
    }
    Rectangle {
        id: sweep
        visible: line.value < 0
        height: parent.height; radius: parent.radius
        width: parent.width * 0.3
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.alpha(Theme.accent, 0) }
            GradientStop { position: 0.5; color: Theme.accent }
            GradientStop { position: 1; color: Theme.alpha(Theme.accent2, 0) }
        }
        NumberAnimation on x {
            running: sweep.visible
            from: -sweep.width; to: line.width
            duration: 1400; loops: Animation.Infinite; easing.type: Easing.InOutSine
        }
    }
}
