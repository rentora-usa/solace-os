import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services

// Desktop widget: a sticky note. Click and type; it saves itself.
DeskCard {
    id: card
    implicitHeight: 190
    color: Theme.alpha(Theme.mix(Theme.elev, Theme.accent, 0.12), 0.82)

    FileView {
        id: file
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/solace/notes.txt"
        printErrors: false
        onLoaded: if (!edit.activeFocus) edit.text = text()
    }
    Timer { id: save; interval: 600; onTriggered: file.setText(edit.text) }

    ColumnLayout {
        anchors { fill: parent; margins: 14 }
        spacing: 6
        RowLayout {
            Icon { name: "sticky_note_2"; size: 16; color: Theme.accent; fill: 1 }
            Label { text: "Notes"; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Label { visible: save.running; text: "saving…"; dim: true; font.pixelSize: 10 }
        }
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: edit.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: edit
                width: flick.width
                wrapMode: TextEdit.Wrap
                color: Theme.text
                selectionColor: Theme.accentSoft
                selectedTextColor: Theme.text
                font.family: Theme.fontSans
                font.pixelSize: 13
                onTextChanged: if (activeFocus) save.restart()
                onCursorRectangleChanged: {
                    if (cursorRectangle.y < flick.contentY) flick.contentY = cursorRectangle.y;
                    else if (cursorRectangle.y + cursorRectangle.height > flick.contentY + flick.height)
                        flick.contentY = cursorRectangle.y + cursorRectangle.height - flick.height;
                }
                Text {
                    visible: edit.text.length === 0 && !edit.activeFocus
                    text: "Jot something down…"
                    color: Theme.dim
                    font: edit.font
                }
            }
        }
    }
}
