import QtQuick
import QtQuick.Layouts
import qs.services

// One setting: title + optional description on the left, controls on the right.
// Inside a SettingGroup it draws as a plain row; on its own it's a card.
Rectangle {
    id: r
    property string title
    property string sub
    property string icon: ""
    property bool inGroup: false
    property bool clickable: false
    signal clicked()
    default property alias trailing: slot.data

    Layout.fillWidth: true
    // Height of the row itself; a trailing control may hang below it (an open Picker).
    readonly property real baseHeight: Math.max(inGroup ? 54 : 58, textCol.implicitHeight + 22)
    readonly property real overflow: {
        let m = 0;
        for (let i = 0; i < slot.children.length; i++) {
            const c = slot.children[i];
            if (c.visible && c.overflow) m = Math.max(m, c.overflow);
        }
        return m;
    }
    implicitHeight: baseHeight + overflow
    z: overflow > 0 ? 5 : 0
    radius: inGroup ? 0 : Theme.rMd
    color: inGroup ? (clickable && hover.containsMouse ? Theme.alpha(Theme.text, 0.04) : "transparent")
                   : Theme.alpha(Theme.elev2, 0.55)
    border.width: inGroup ? 0 : 1
    border.color: Theme.borderSoft

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: r.clickable
        enabled: r.clickable
        cursorShape: r.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: r.clicked()
    }
    RowLayout {
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 16; rightMargin: 14 }
        height: r.baseHeight
        spacing: 14
        Icon { visible: r.icon.length > 0; name: r.icon; size: 20; color: Theme.dim }
        ColumnLayout {
            id: textCol
            Layout.fillWidth: true
            spacing: 2
            Label { Layout.fillWidth: true; text: r.title; font.pixelSize: 14; font.weight: Font.Medium }
            Label { Layout.fillWidth: true; text: r.sub; dim: true; font.pixelSize: 12; visible: text.length > 0; wrapMode: Text.Wrap; elide: Text.ElideNone }
        }
        Row { id: slot; spacing: 8; Layout.alignment: Qt.AlignVCenter }
    }
}
