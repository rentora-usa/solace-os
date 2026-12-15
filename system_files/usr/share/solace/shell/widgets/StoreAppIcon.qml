import QtQuick
import qs.services

// An app icon for the Store: Flathub icon, or a tinted placeholder.
Item {
    id: ai
    property var app: null
    property int size: 48
    implicitWidth: size; implicitHeight: size
    Image {
        id: aimg
        anchors.fill: parent
        source: { const i = ai.app?.icon ?? ""; return i.startsWith("/") ? "file://" + i : i; }
        sourceSize: Qt.size(ai.size * 2, ai.size * 2)
        asynchronous: true
        smooth: true
        mipmap: true
        visible: status === Image.Ready
    }
    Rectangle {
        visible: aimg.status !== Image.Ready
        anchors.fill: parent
        radius: ai.size * 0.24
        color: Theme.accentSoft
        Icon { anchors.centerIn: parent; name: "apps"; size: ai.size * 0.5; color: Theme.accent }
    }
}

