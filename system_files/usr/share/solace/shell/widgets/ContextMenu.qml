import QtQuick
import QtQuick.Layouts
import qs.services

// A context menu drawn inside a full-screen surface. Call show(x, y, items) with
// items: [{ icon, label, action: function, danger?, enabled? } | { separator: true }].
Item {
    id: menu
    anchors.fill: parent
    visible: open
    z: 1000
    property bool open: false
    property var items: []
    property real px: 0
    property real py: 0

    function show(x, y, list) {
        items = list;
        px = x; py = y;
        open = true;
        box.forceActiveFocus();
    }
    function close() { open = false; }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: menu.close()
    }
    Rectangle {
        id: box
        x: Math.min(menu.px, menu.width - width - 8)
        y: Math.min(menu.py, menu.height - height - 8)
        width: Math.max(220, col.implicitWidth + 12)
        height: col.implicitHeight + 12
        radius: Theme.rMd
        color: Theme.alpha(Theme.elev, 0.97)
        border.width: 1
        border.color: Theme.border
        focus: menu.open
        Keys.onEscapePressed: menu.close()
        transformOrigin: Item.TopLeft
        scale: menu.open ? 1 : 0.92
        opacity: menu.open ? 1 : 0
        Behavior on scale { NumberAnimation { duration: Theme.motion(140); easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Theme.motion(110) } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
            spacing: 1
            Repeater {
                model: menu.items
                Item {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool sep: !!modelData.separator
                    readonly property bool on: modelData.enabled !== false
                    Layout.fillWidth: true
                    implicitHeight: sep ? 9 : 32
                    implicitWidth: row.implicitWidth + 24
                    Rectangle { visible: entry.sep; anchors.centerIn: parent; width: parent.width - 12; height: 1; color: Theme.border }
                    Rectangle {
                        visible: !entry.sep
                        anchors.fill: parent
                        radius: Theme.rSm
                        color: m.containsMouse && entry.on ? (entry.modelData.danger ? Theme.alpha(Theme.danger, 0.16) : Theme.accentSoft) : "transparent"
                    }
                    RowLayout {
                        id: row
                        visible: !entry.sep
                        anchors { fill: parent; leftMargin: 10; rightMargin: 12 }
                        spacing: 10
                        Icon { name: entry.modelData.icon ?? ""; size: 17; color: entry.modelData.danger ? Theme.danger : Theme.dim; opacity: entry.on ? 1 : 0.4 }
                        Label { Layout.fillWidth: true; text: entry.modelData.label ?? ""; font.pixelSize: 13; color: entry.modelData.danger ? Theme.danger : Theme.text; opacity: entry.on ? 1 : 0.4 }
                        Label { visible: !!entry.modelData.hint; text: entry.modelData.hint ?? ""; role: "mono"; dim: true; font.pixelSize: 10 }
                    }
                    MouseArea {
                        id: m
                        anchors.fill: parent
                        enabled: !entry.sep && entry.on
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { const act = menu.items[entry.index]?.action; menu.close(); if (act) act(); }
                    }
                }
            }
        }
    }
}
