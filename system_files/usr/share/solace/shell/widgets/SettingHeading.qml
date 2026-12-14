import QtQuick
import QtQuick.Layouts
import qs.services

// Page title: accent eyebrow, display title, optional one-line intro.
ColumnLayout {
    property string eyebrow
    property string title
    property string intro: ""
    spacing: 4
    Layout.fillWidth: true
    Layout.bottomMargin: 8
    Label { text: parent.eyebrow; role: "eyebrow"; color: Theme.accent }
    Label { text: parent.title; role: "display"; font.pixelSize: 24; font.weight: Font.Bold }
    Label { Layout.fillWidth: true; visible: text.length > 0; text: parent.intro; dim: true; wrapMode: Text.Wrap; elide: Text.ElideNone; Layout.topMargin: 2 }
}
