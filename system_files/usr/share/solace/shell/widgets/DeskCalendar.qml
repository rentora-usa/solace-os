import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

// Desktop widget: this month, today highlighted; arrows to look ahead or back.
DeskCard {
    id: card
    implicitHeight: col.implicitHeight + 28
    SystemClock { id: clock; precision: SystemClock.Hours }
    property int offset: 0
    readonly property date month: new Date(clock.date.getFullYear(), clock.date.getMonth() + offset, 1)
    // weeks start on Monday
    readonly property var cells: {
        const first = (month.getDay() + 6) % 7;
        const days = new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(month.getFullYear(), month.getMonth(), i - first + 1);
            out.push({ d: d.getDate(), inMonth: d.getMonth() === month.getMonth(),
                       today: d.toDateString() === clock.date.toDateString() });
        }
        return first + days > 35 ? out : out.slice(0, 35);
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            Label { text: Qt.formatDate(card.month, "MMMM yyyy"); role: "display"; font.pixelSize: 15 }
            Item { Layout.fillWidth: true }
            IconButton { icon: "chevron_left"; iconSize: 18; onClicked: card.offset -= 1 }
            IconButton { visible: card.offset !== 0; icon: "today"; iconSize: 16; onClicked: card.offset = 0 }
            IconButton { icon: "chevron_right"; iconSize: 18; onClicked: card.offset += 1 }
        }
        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 2
            columnSpacing: 0
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Label { required property string modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; dim: true; font.pixelSize: 10; role: "mono" }
            }
            Repeater {
                model: card.cells
                Item {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 28
                    Rectangle {
                        anchors.centerIn: parent
                        width: 26; height: 26; radius: 13
                        color: parent.modelData.today ? Theme.accent : "transparent"
                    }
                    Label {
                        anchors.centerIn: parent
                        text: parent.modelData.d
                        font.pixelSize: 12
                        font.weight: parent.modelData.today ? Font.Bold : Font.Normal
                        color: parent.modelData.today ? Theme.accentInk : Theme.text
                        opacity: parent.modelData.inMonth ? 1 : 0.35
                    }
                }
            }
        }
    }
}
