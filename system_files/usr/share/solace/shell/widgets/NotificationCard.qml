import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.services

// One notification: app icon, summary, body, action buttons.
Rectangle {
    id: card
    required property var notif
    property bool compact: false
    signal closeRequested()

    implicitHeight: content.implicitHeight + 24
    radius: 9 + 2
    color: Theme.elev
    border.width: 1
    border.color: notif?.urgency === NotificationUrgency.Critical ? Theme.alpha(Theme.danger, 0.6) : Theme.border

    readonly property string iconSource: {
        if (!notif) return "";
        if (notif.image) return notif.image;
        if (notif.appIcon) return notif.appIcon.startsWith("/") || notif.appIcon.startsWith("file:") ? notif.appIcon : Quickshell.iconPath(notif.appIcon, "dialog-information");
        return "";
    }

    // Accent bar on the left, like the site's .mock-notif
    Rectangle {
        width: 3
        radius: 1.5
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 10 }
        color: card.notif?.urgency === NotificationUrgency.Critical ? Theme.danger : Theme.accent
    }

    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12; leftMargin: 22 }
        spacing: 12

        Rectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 36; implicitHeight: 36
            radius: Theme.rSm
            color: Theme.elev2
            visible: card.iconSource !== ""
            IconImage {
                anchors.centerIn: parent
                implicitSize: 26
                source: card.iconSource
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: card.notif?.appName ?? ""
                    role: "eyebrow"
                    dim: true
                    font.pixelSize: 10
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: "✕"
                    dim: true
                    font.pixelSize: 11
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.closeRequested()
                    }
                }
            }
            Label {
                Layout.fillWidth: true
                text: card.notif?.summary ?? ""
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: card.notif?.body ?? ""
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: card.compact ? 2 : 5
                elide: Text.ElideRight
                color: Theme.dim
                font.family: Theme.fontSans
                font.pixelSize: 13
                linkColor: Theme.accent
            }
            RowLayout {
                Layout.topMargin: 6
                visible: (card.notif?.actions?.length ?? 0) > 0
                spacing: 6
                Repeater {
                    model: card.notif?.actions ?? []
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        implicitWidth: actLabel.implicitWidth + 22
                        implicitHeight: 28
                        radius: Theme.rSm
                        color: index === 0 ? Theme.accent : actMouse.containsMouse ? Theme.elev2 : "transparent"
                        border.width: index === 0 ? 0 : 1
                        border.color: Theme.border
                        Label {
                            id: actLabel
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            color: parent.index === 0 ? Theme.accentInk : Theme.text
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                        MouseArea {
                            id: actMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.modelData.invoke()
                        }
                    }
                }
            }
        }
    }
}
