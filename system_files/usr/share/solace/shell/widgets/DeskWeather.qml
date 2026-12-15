import QtQuick
import QtQuick.Layouts
import qs.services

// Desktop widget: current weather and the next four days.
DeskCard {
    id: card
    implicitHeight: col.implicitHeight + 28
    readonly property var c: Weather.current
    readonly property string unit: Settings.opts.weatherFahrenheit ? "°F" : "°C"

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 10

        Label {
            visible: !Weather.placeSet
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            dim: true
            text: "Choose your town in Settings → Desktop to see the weather."
        }
        Label { visible: Weather.placeSet && !card.c; dim: true; text: Weather.failed ? "Weather isn't available right now." : "Getting the weather…" }

        RowLayout {
            visible: !!card.c
            Layout.fillWidth: true
            spacing: 12
            Icon { name: Weather.icon(card.c?.code ?? 0, card.c?.isDay); size: 46; fill: 1; color: Theme.accent }
            ColumnLayout {
                spacing: 0
                Label { text: (card.c?.temp ?? "") + card.unit; role: "display"; font.pixelSize: 30; font.weight: Font.DemiBold }
                Label { text: Weather.words(card.c?.code ?? 0); dim: true; font.pixelSize: 12 }
            }
            Item { Layout.fillWidth: true }
            ColumnLayout {
                spacing: 1
                Label { Layout.alignment: Qt.AlignRight; text: Settings.opts.weatherPlace.split(",")[0]; font.weight: Font.DemiBold; font.pixelSize: 12 }
                Label { Layout.alignment: Qt.AlignRight; text: "Feels " + (card.c?.feels ?? "") + "° · " + (card.c?.humidity ?? "") + "%"; dim: true; font.pixelSize: 11 }
                Label { Layout.alignment: Qt.AlignRight; text: "Wind " + (card.c?.wind ?? "") + (Settings.opts.weatherFahrenheit ? " mph" : " km/h"); dim: true; font.pixelSize: 11 }
            }
        }
        Rectangle { visible: !!card.c; Layout.fillWidth: true; implicitHeight: 1; color: Theme.borderSoft }
        RowLayout {
            visible: !!card.c && Weather.days.length > 1
            Layout.fillWidth: true
            spacing: 0
            Repeater {
                model: Weather.days.slice(1, 5)
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 3
                    Label { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDate(new Date(modelData.date + "T12:00:00"), "ddd"); dim: true; font.pixelSize: 11 }
                    Icon { Layout.alignment: Qt.AlignHCenter; name: Weather.icon(modelData.code, true); size: 20; fill: 1; color: Theme.accent2 }
                    Label { Layout.alignment: Qt.AlignHCenter; text: modelData.max + "° " ; font.pixelSize: 12; font.weight: Font.DemiBold }
                    Label { Layout.alignment: Qt.AlignHCenter; text: modelData.min + "°"; dim: true; font.pixelSize: 11 }
                }
            }
        }
    }
}
