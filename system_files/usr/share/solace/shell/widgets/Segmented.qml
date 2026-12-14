import QtQuick
import qs.services

// A row of mutually exclusive options. model: [{ value, label, icon? }]
Rectangle {
    id: seg
    property var model: []
    property var value
    signal picked(var value)
    implicitWidth: row.implicitWidth + 6
    implicitHeight: 34
    radius: Theme.rSm
    color: Theme.elev
    border.width: 1
    border.color: Theme.border
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2
        Repeater {
            model: seg.model
            Rectangle {
                required property var modelData
                readonly property bool sel: seg.value === modelData.value
                width: inner.implicitWidth + 22
                height: 28
                radius: Theme.rSm - 2
                color: sel ? Theme.accent : m.containsMouse ? Theme.alpha(Theme.text, 0.06) : "transparent"
                Row {
                    id: inner
                    anchors.centerIn: parent
                    spacing: 5
                    Icon { visible: !!parent.parent.modelData.icon; name: parent.parent.modelData.icon ?? ""; size: 15; anchors.verticalCenter: parent.verticalCenter; color: parent.parent.sel ? Theme.accentInk : Theme.dim }
                    Label { text: parent.parent.modelData.label; font.pixelSize: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter; color: parent.parent.sel ? Theme.accentInk : Theme.text }
                }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: seg.picked(parent.modelData.value) }
            }
        }
    }
}
