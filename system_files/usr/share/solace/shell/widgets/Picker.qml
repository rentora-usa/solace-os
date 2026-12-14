import QtQuick
import QtQuick.Layouts
import qs.services

// A compact dropdown: shows the current choice; clicking opens a list just below
// (inline, so it works inside layer-shell surfaces). model: [{ value, label, sub? }]
// Set `searchable` for long lists (time zones, keyboard layouts).
ColumnLayout {
    id: p
    property var model: []
    property var value
    property string placeholder: "Choose…"
    property bool searchable: false
    property int maxVisible: 7
    property real buttonWidth: 260
    property bool open: false
    signal picked(var value)
    spacing: 6

    readonly property var current: model.find(o => o.value === value) ?? null
    readonly property var filtered: {
        const q = search.text.trim().toLowerCase();
        if (!q) return model;
        return model.filter(o => (o.label + " " + (o.sub ?? "") + " " + o.value).toLowerCase().includes(q));
    }

    Rectangle {
        Layout.preferredWidth: p.buttonWidth
        implicitHeight: 34
        radius: Theme.rSm
        color: bm.containsMouse ? Theme.elev2 : Theme.elev
        border.width: 1
        border.color: p.open ? Theme.accent : Theme.border
        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
            Label { Layout.fillWidth: true; text: p.current ? p.current.label : p.placeholder; dim: !p.current; font.pixelSize: 13 }
            Icon { name: p.open ? "expand_less" : "expand_more"; size: 18; color: Theme.dim }
        }
        MouseArea {
            id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { p.open = !p.open; if (p.open && p.searchable) Qt.callLater(search.focusInput); }
        }
    }

    Rectangle {
        visible: p.open
        Layout.preferredWidth: Math.max(p.buttonWidth, 300)
        implicitHeight: listCol.implicitHeight + 12
        radius: Theme.rSm
        color: Theme.elev
        border.width: 1
        border.color: Theme.border
        ColumnLayout {
            id: listCol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
            spacing: 2
            TextBox { id: search; visible: p.searchable; Layout.fillWidth: true; icon: "search"; placeholder: "Search"; onAccepted: if (p.filtered.length) { p.picked(p.filtered[0].value); p.open = false; } }
            ListView {
                Layout.fillWidth: true
                implicitHeight: Math.min(p.filtered.length, p.maxVisible) * 34
                clip: true
                model: p.filtered
                boundsBehavior: Flickable.StopAtBounds
                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 34
                    radius: Theme.rSm - 2
                    readonly property bool sel: modelData.value === p.value
                    color: sel ? Theme.accentSoft : im.containsMouse ? Theme.alpha(Theme.text, 0.06) : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        spacing: 8
                        Label { text: parent.parent.modelData.label; font.pixelSize: 13; Layout.fillWidth: !parent.parent.modelData.sub }
                        Label { visible: !!parent.parent.modelData.sub; text: parent.parent.modelData.sub ?? ""; dim: true; font.pixelSize: 11; Layout.fillWidth: true }
                        Icon { visible: parent.parent.sel; name: "check"; size: 16; color: Theme.accent }
                    }
                    MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { p.picked(parent.modelData.value); p.open = false; } }
                }
            }
            Label { visible: p.filtered.length === 0; text: "No matches"; dim: true; Layout.margins: 8 }
        }
    }
}
