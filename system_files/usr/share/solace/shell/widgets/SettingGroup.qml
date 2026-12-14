import QtQuick
import QtQuick.Layouts
import qs.services

// A card that stacks SettingRows (set inGroup: true on them) with hairline dividers.
// Optional title sits above the card in the eyebrow style.
ColumnLayout {
    id: g
    property string title: ""
    default property alias rows: col.data
    Layout.fillWidth: true
    spacing: 8

    Label { visible: g.title.length > 0; text: g.title; role: "eyebrow"; dim: true; Layout.leftMargin: 4; Layout.topMargin: 6 }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: col.implicitHeight
        radius: Theme.rMd
        color: Theme.alpha(Theme.elev2, 0.55)
        border.width: 1
        border.color: Theme.borderSoft
        clip: true
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top }
            spacing: 0
        }
        // dividers between visible rows
        Repeater {
            model: col.children.length
            Rectangle {
                required property int index
                readonly property var it: col.children[index]
                visible: !!it && it.visible && it.height > 0 && it.y > 0.5
                x: 16; width: parent.width - 32; height: 1
                y: it.y
                color: Theme.borderSoft
            }
        }
    }
}
