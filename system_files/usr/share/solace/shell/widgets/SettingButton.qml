import QtQuick
import qs.services

Rectangle {
    id: b
    property string text
    property string icon: ""
    property bool primary: false
    property bool danger: false
    property bool enabled_: true
    signal clicked()
    implicitWidth: row.implicitWidth + 26
    implicitHeight: 34
    radius: Theme.rSm
    opacity: enabled_ ? 1 : 0.5
    color: primary ? (danger ? Theme.danger : Theme.accent)
         : bm.containsMouse && enabled_ ? Theme.elev2 : "transparent"
    border.width: primary ? 0 : 1
    border.color: danger && !primary ? Theme.alpha(Theme.danger, 0.5) : Theme.border
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon { visible: b.icon.length > 0; name: b.icon; size: 16; anchors.verticalCenter: parent.verticalCenter; color: b.primary ? Theme.accentInk : b.danger ? Theme.danger : Theme.text }
        Label { text: b.text; font.weight: Font.DemiBold; font.family: Theme.fontDisplay; anchors.verticalCenter: parent.verticalCenter; color: b.primary ? Theme.accentInk : b.danger ? Theme.danger : Theme.text }
    }
    MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: b.enabled_ ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (b.enabled_) b.clicked() }
}
