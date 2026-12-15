import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.widgets

// Solace Settings. A grouped sidebar on the left; each page lives in
// modules/settings/<Name>Page.qml and is loaded only while it's shown.
LazyLoader {
    active: Ui.settingsOpen

    PanelWindow {
        id: win
        screen: Niri.focusedScreen()
        WlrLayershell.namespace: "solace-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        readonly property var groups: [
            { title: "", pages: [
                { id: "network", icon: "wifi", label: "Network", file: "NetworkPage" },
                { id: "bluetooth", icon: "bluetooth", label: "Bluetooth", file: "BluetoothPage" }
            ] },
            { title: "Device", pages: [
                { id: "sound", icon: "volume_up", label: "Sound", file: "SoundPage" },
                { id: "displays", icon: "desktop_windows", label: "Displays", file: "DisplaysPage" },
                { id: "input", icon: "keyboard", label: "Keyboard & mouse", file: "InputPage" },
                { id: "printers", icon: "print", label: "Printers", file: "PrintersPage" },
                { id: "phone", icon: "smartphone", label: "Phone", file: "PhonePage" },
                { id: "power", icon: "battery_charging_full", label: "Power", file: "PowerPage" }
            ] },
            { title: "Personal", pages: [
                { id: "appearance", icon: "palette", label: "Appearance", file: "AppearancePage" },
                { id: "desktop", icon: "tune", label: "Desktop", file: "DesktopPage" },
                { id: "apps", icon: "apps", label: "Default apps", file: "AppsPage" }
            ] },
            { title: "System", pages: [
                { id: "datetime", icon: "schedule", label: "Date & time", file: "DateTimePage" },
                { id: "system", icon: "deployed_code_history", label: "Updates & snapshots", file: "SystemPage" },
                { id: "backup", icon: "backup", label: "Backup", file: "BackupPage" },
                { id: "about", icon: "info", label: "About", file: "AboutPage" }
            ] }
        ]
        readonly property var allPages: groups.reduce((a, g) => a.concat(g.pages), [])
        // Older names still route somewhere sensible (IPC: settings open behaviour).
        readonly property string pageId: ({ behaviour: "desktop" })[Ui.settingsPage] ?? Ui.settingsPage
        readonly property var page: allPages.find(p => p.id === pageId) ?? allPages.find(p => p.id === "appearance")

        Rectangle {
            anchors.fill: parent
            color: Theme.scrim
            MouseArea { anchors.fill: parent; onClicked: Ui.settingsOpen = false }
        }

        Surface {
            id: card
            width: Math.min(1060, win.width - 80)
            height: Math.min(740, win.height - 110)
            anchors.centerIn: parent
            anchors.verticalCenterOffset: shown ? 0 : 16
            scale: shown ? 1 : 0.97
            Behavior on scale { NumberAnimation { duration: Theme.motion(300); easing.type: Easing.OutCubic } }
            opacity: shown ? 1 : 0
            radius: Theme.rLg
            property bool shown: false
            Component.onCompleted: shown = true
            Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: Theme.motion(240); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.motion(180) } }
            focus: true
            Keys.onEscapePressed: Ui.settingsOpen = false

            MouseArea { anchors.fill: parent }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // ------------------------------------------------ sidebar
                Rectangle {
                    Layout.fillHeight: true
                    implicitWidth: 236
                    color: Theme.alpha(Theme.elev2, 0.5)
                    radius: Theme.rLg
                    Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: Theme.rLg; color: parent.color }
                    Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: 1; color: Theme.border }

                    ColumnLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 2

                        RowLayout {
                            Layout.margins: 6
                            Layout.bottomMargin: 12
                            spacing: 9
                            LogoMark { size: 22 }
                            Label { text: "Settings"; role: "display"; font.pixelSize: 17 }
                        }

                        Flickable {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentHeight: nav.implicitHeight
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            ColumnLayout {
                                id: nav
                                width: parent.width
                                spacing: 2
                                Repeater {
                                    model: win.groups
                                    ColumnLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Label {
                                            visible: parent.modelData.title.length > 0
                                            text: parent.modelData.title
                                            role: "eyebrow"; dim: true; font.pixelSize: 10
                                            Layout.leftMargin: 10; Layout.topMargin: 12; Layout.bottomMargin: 4
                                        }
                                        Repeater {
                                            model: parent.modelData.pages
                                            Rectangle {
                                                required property var modelData
                                                readonly property bool sel: win.page.id === modelData.id
                                                Layout.fillWidth: true
                                                implicitHeight: 36
                                                radius: 7
                                                color: sel ? Theme.accentSoft : navMouse.containsMouse ? Theme.alpha(Theme.text, 0.05) : "transparent"
                                                RowLayout {
                                                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                                    spacing: 10
                                                    Icon { name: parent.parent.modelData.icon; size: 18; fill: parent.parent.sel ? 1 : 0; color: parent.parent.sel ? Theme.accent : Theme.dim }
                                                    Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignLeft; text: parent.parent.modelData.label; color: parent.parent.sel ? Theme.text : Theme.dim; font.weight: parent.parent.sel ? Font.DemiBold : Font.Normal }
                                                }
                                                MouseArea { id: navMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.settingsPage = parent.modelData.id }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        Label { Layout.margins: 6; text: "Solace " + SysInfo.version + " · " + SysInfo.codename + (SysInfo.build ? " · " + SysInfo.build : ""); role: "mono"; dim: true; font.pixelSize: 11 }
                    }
                }

                // ------------------------------------------------ page
                Flickable {
                    id: scroller
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: loader.height + 64
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Loader {
                        id: loader
                        x: 32; y: 30
                        width: scroller.width - 64
                        source: Qt.resolvedUrl("settings/" + win.page.file + ".qml")
                        onLoaded: { scroller.contentY = 0; pageIn.restart(); }
                        transform: Translate { id: pageShift }
                        ParallelAnimation {
                            id: pageIn
                            NumberAnimation { target: loader; property: "opacity"; from: 0; to: 1; duration: Theme.motion(200) }
                            NumberAnimation { target: pageShift; property: "y"; from: 10; to: 0; duration: Theme.motion(280); easing.type: Easing.OutCubic }
                        }
                    }
                }
            }

            IconButton {
                anchors { top: parent.top; right: parent.right; margins: 12 }
                icon: "close"
                onClicked: Ui.settingsOpen = false
            }
        }
    }
}
