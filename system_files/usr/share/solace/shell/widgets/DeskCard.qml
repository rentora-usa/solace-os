import QtQuick
import qs.services

// The frosted card every desktop widget sits on.
Rectangle {
    id: dc
    implicitWidth: 340
    radius: Theme.rLg
    color: Theme.alpha(Theme.elev, 0.72)
    border.width: 1
    border.color: Theme.borderSoft
    // fade + rise in when it appears
    opacity: 0
    transform: Translate { id: rise; y: 10 }
    Component.onCompleted: appear.start()
    ParallelAnimation {
        id: appear
        NumberAnimation { target: dc; property: "opacity"; to: 1; duration: Theme.motion(320) }
        NumberAnimation { target: rise; property: "y"; to: 0; duration: Theme.motion(420); easing.type: Easing.OutCubic }
    }
}
