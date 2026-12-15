import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.widgets

// Shown once after booting into a new snapshot: what changed in this release.
// Content: /usr/share/solace/whats-new.json ({ title, intro, items: [{ icon, title, body }] }).
Scope {
    id: root
    property var notes: null
    property bool open: false

    FileView {
        path: "/usr/share/solace/whats-new.json"
        printErrors: false
        onLoaded: { try { root.notes = JSON.parse(text()); } catch (e) { console.warn("[solace-debug] whatsnew parse", e); } console.warn("[solace-debug] whatsnew loaded", !!root.notes); root.decide(); }
        onLoadFailed: err => console.warn("[solace-debug] whatsnew load failed", err)
    }
    // Wait until both the build number and the user's settings are known.
    Connections { target: Settings; function onLoadedChanged() { root.decide(); } }
    Connections { target: SysInfo; function onBuildChanged() { root.decide(); } }
    function decide() {
        if (!Settings.loaded || !SysInfo.build || !notes) return;
        const seen = Settings.opts.lastSeenBuild;
        if (seen !== SysInfo.build) {
            Settings.opts.lastSeenBuild = SysInfo.build;
            // A fresh install gets the welcome instead (no previous build).
            if (seen) open = true;
        }
    }
    IpcHandler {
        target: "whatsnew"
        function show(): void { console.warn("[solace-debug] whatsnew show, notes:", !!root.notes); root.open = true; }
        function hide(): void { root.open = false; }
    }

    LazyLoader {
        active: root.open && !!root.notes

        PanelWindow {
            id: win
            screen: Niri.focusedScreen()
            WlrLayershell.namespace: "solace-panel"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                color: Theme.scrim
                opacity: card.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.motion(260) } }
                MouseArea { anchors.fill: parent; onClicked: root.open = false }
            }

            Surface {
                id: card
                width: 620
                height: Math.min(col.implicitHeight + 64, win.height - 120)
                anchors.centerIn: parent
                radius: Theme.rLg
                clip: true
                property bool shown: false
                Component.onCompleted: shown = true
                opacity: shown ? 1 : 0
                scale: shown ? 1 : 0.94
                Behavior on opacity { NumberAnimation { duration: Theme.motion(260) } }
                Behavior on scale { NumberAnimation { duration: Theme.motion(420); easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                focus: true
                Keys.onEscapePressed: root.open = false
                Keys.onReturnPressed: root.open = false

                MouseArea { anchors.fill: parent }

                // Glow behind the header
                Rectangle {
                    width: parent.width; height: 220
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.alpha(Theme.accent, 0.16) }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }

                ColumnLayout {
                    id: col
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 32 }
                    spacing: 18

                    RowLayout {
                        spacing: 16
                        LogoMark {
                            size: 54
                            RotationAnimation on rotation { from: -30; to: 0; duration: Theme.motion(900); easing.type: Easing.OutCubic; running: card.shown }
                        }
                        ColumnLayout {
                            spacing: 2
                            Label { text: "Snapshot " + SysInfo.build + " · What's new"; role: "eyebrow"; color: Theme.accent }
                            Label { text: root.notes?.title ?? ""; role: "display"; font.pixelSize: 26; font.weight: Font.Bold }
                        }
                    }
                    Label { visible: text.length > 0; text: root.notes?.intro ?? ""; dim: true; wrapMode: Text.Wrap; Layout.fillWidth: true }

                    Repeater {
                        model: root.notes?.items ?? []
                        RowLayout {
                            id: item
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            spacing: 14
                            // staggered entrance
                            opacity: card.shown ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.motion(300 + item.index * 70) } }
                            transform: Translate {
                                x: card.shown ? 0 : 18
                                Behavior on x { NumberAnimation { duration: Theme.motion(380 + item.index * 70); easing.type: Easing.OutCubic } }
                            }
                            Rectangle {
                                Layout.alignment: Qt.AlignTop
                                implicitWidth: 38; implicitHeight: 38; radius: 11
                                color: Theme.accentSoft
                                Icon { anchors.centerIn: parent; name: item.modelData.icon; size: 20; color: Theme.accent; fill: 1 }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Label { text: item.modelData.title; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                Label { text: item.modelData.body; dim: true; font.pixelSize: 13; wrapMode: Text.Wrap; Layout.fillWidth: true }
                            }
                        }
                    }

                    RowLayout {
                        Layout.topMargin: 6
                        Item { Layout.fillWidth: true }
                        SettingButton { text: "Release notes"; icon: "open_in_new"; onClicked: Quickshell.execDetached(["xdg-open", "https://rentora-usa.github.io/solace-linux.github.io/roadmap.html"]) }
                        SettingButton { text: "Let's go"; primary: true; onClicked: root.open = false }
                    }
                }
            }
        }
    }
}
