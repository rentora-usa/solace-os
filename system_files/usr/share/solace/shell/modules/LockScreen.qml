import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.services
import qs.widgets

// Secure lock (ext-session-lock): big phase-tinted clock, password via PAM.
Scope {
    id: root

    property string password: ""
    property string error: ""
    property bool checking: false
    // more than one person has an account here → offer "Switch user"
    property bool otherUsers: false
    Process {
        running: true
        command: ["sh", "-c", "getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 && $7 !~ /nologin/' | wc -l"]
        stdout: StdioCollector { onStreamFinished: root.otherUsers = parseInt(text) > 1 }
    }

    PamContext {
        id: pam
        onPamMessage: {
            if (responseRequired) respond(root.password);
        }
        onCompleted: result => {
            root.checking = false;
            if (result === PamResult.Success) {
                root.password = "";
                root.error = "";
                Ui.locked = false;
            } else {
                root.password = "";
                root.error = "That password didn't work";
            }
        }
    }
    function submit() {
        if (checking || password.length === 0) return;
        checking = true;
        error = "";
        pam.start();
    }

    WlSessionLock {
        id: lock
        locked: Ui.locked

        WlSessionLockSurface {
            id: surface
            color: Theme.bg

            // Same living backdrop as the desktop, but quieter.
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.mix(Theme.bg, Theme.accent, 0.10) }
                    GradientStop { position: 0.55; color: Theme.bg }
                    GradientStop { position: 1; color: Theme.mix(Theme.bg, Theme.accent2, 0.10) }
                }
            }

            SystemClock { id: clock; precision: SystemClock.Seconds }

            ColumnLayout {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -40
                spacing: 6

                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDateTime(clock.date, "dddd, MMMM d")
                    role: "eyebrow"
                    color: Theme.accent
                    font.pixelSize: 13
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDateTime(clock.date, Settings.opts.clock24 ? "HH:mm" : "h:mm")
                    role: "display"
                    font.pixelSize: 120
                    font.weight: Font.Bold
                    font.letterSpacing: -4
                    font.features: ({ "tnum": 1 })
                }

                // Password field
                Rectangle {
                    id: field
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 30
                    implicitWidth: 320
                    implicitHeight: 50
                    radius: 25
                    color: Theme.alpha(Theme.elev, 0.85)
                    border.width: 1
                    border.color: root.error ? Theme.danger : input.activeFocus ? Theme.alpha(Theme.accent, 0.6) : Theme.border

                    property real shake: 0
                    transform: Translate { x: Math.sin(field.shake * Math.PI * 6) * 10 * (1 - field.shake) }
                    NumberAnimation on shake { id: shakeAnim; running: false; from: 0; to: 1; duration: Theme.motion(420) }
                    Connections {
                        target: root
                        function onErrorChanged() { if (root.error) shakeAnim.restart(); }
                    }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 20; rightMargin: 8 }
                        spacing: 10
                        Icon { name: "lock"; size: 18; color: Theme.dim; fill: 1 }
                        TextInput {
                            id: input
                            Layout.fillWidth: true
                            focus: true
                            echoMode: TextInput.Password
                            passwordCharacter: "●"
                            color: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 16
                            font.letterSpacing: 2
                            enabled: !root.checking
                            text: root.password
                            onTextEdited: root.password = text
                            onAccepted: root.submit()
                            Component.onCompleted: forceActiveFocus()
                            Label {
                                visible: input.text.length === 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.checking ? "Checking…" : "Password"
                                dim: true
                                font.pixelSize: 15
                            }
                        }
                        Rectangle {
                            implicitWidth: 34; implicitHeight: 34; radius: 17
                            color: Theme.accent
                            opacity: root.password.length > 0 ? 1 : 0.35
                            Icon { anchors.centerIn: parent; name: "arrow_forward"; size: 18; color: Theme.accentInk }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.submit() }
                        }
                    }
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 6
                    text: root.error
                    color: Theme.danger
                    font.pixelSize: 12
                    opacity: root.error ? 1 : 0
                }

                // Now playing: control music without unlocking.
                Rectangle {
                    id: lockMedia
                    visible: Media.hasPlayer
                    readonly property var p: Media.player
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 26
                    implicitWidth: 360
                    implicitHeight: 76
                    radius: Theme.rLg
                    color: Theme.alpha(Theme.elev, 0.7)
                    border.width: 1; border.color: Theme.borderSoft
                    RowLayout {
                        anchors { fill: parent; margins: 10 }
                        spacing: 12
                        Rectangle {
                            implicitWidth: 56; implicitHeight: 56; radius: Theme.rMd
                            color: Theme.accentSoft
                            clip: true
                            Icon { anchors.centerIn: parent; name: "music_note"; size: 24; color: Theme.accent; visible: lockArt.status !== Image.Ready }
                            Image { id: lockArt; anchors.fill: parent; source: lockMedia.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(112, 112) }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label { Layout.fillWidth: true; text: lockMedia.p?.trackTitle ?? ""; font.weight: Font.DemiBold }
                            Label { Layout.fillWidth: true; text: lockMedia.p?.trackArtist || lockMedia.p?.identity || ""; dim: true; font.pixelSize: 12 }
                        }
                        IconButton { icon: "skip_previous"; iconSize: 20; enabled: lockMedia.p?.canGoPrevious ?? false; onClicked: lockMedia.p.previous() }
                        IconButton { icon: lockMedia.p?.isPlaying ? "pause" : "play_arrow"; iconSize: 22; active: true; onClicked: Media.toggle() }
                        IconButton { icon: "skip_next"; iconSize: 20; enabled: lockMedia.p?.canGoNext ?? false; onClicked: lockMedia.p.next() }
                    }
                }
            }


            // Waiting notifications: counts per app only; what they say stays private until you unlock.
            Column {
                visible: Notifs.count > 0
                anchors { top: parent.top; right: parent.right; margins: 30 }
                spacing: 8
                Repeater {
                    model: {
                        const by = {};
                        for (const n of Notifs.history) { const a = n.appName || "Notifications"; by[a] = (by[a] || 0) + 1; }
                        return Object.keys(by).slice(0, 5).map(a => ({ app: a, n: by[a] }));
                    }
                    Rectangle {
                        required property var modelData
                        anchors.right: parent.right
                        implicitWidth: nRow.implicitWidth + 24
                        implicitHeight: 38
                        radius: 19
                        color: Theme.alpha(Theme.elev, 0.7)
                        border.width: 1; border.color: Theme.borderSoft
                        RowLayout {
                            id: nRow
                            anchors.centerIn: parent
                            spacing: 8
                            Icon { name: "notifications"; size: 16; color: Theme.accent; fill: 1 }
                            Label { text: modelData.app; font.weight: Font.DemiBold; font.pixelSize: 12 }
                            Rectangle {
                                implicitWidth: Math.max(20, cnt.implicitWidth + 10); implicitHeight: 20; radius: 10
                                color: Theme.accentSoft
                                Label { id: cnt; anchors.centerIn: parent; text: modelData.n; font.pixelSize: 11; color: Theme.accent }
                            }
                        }
                    }
                }
            }

            // Power, and switching to another account
            RowLayout {
                anchors { bottom: parent.bottom; right: parent.right; margins: 26 }
                spacing: 4
                IconButton { visible: root.otherUsers; icon: "switch_account"; tooltip: "Switch user"; onClicked: Quickshell.execDetached(["busctl", "call", "--system", "org.freedesktop.DisplayManager", "/org/freedesktop/DisplayManager/Seat0", "org.freedesktop.DisplayManager.Seat", "SwitchToGreeter"]) }
                IconButton { icon: "bedtime"; tooltip: "Sleep"; onClicked: Quickshell.execDetached(["systemctl", "suspend"]) }
                IconButton { icon: "restart_alt"; tooltip: "Restart"; onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
                IconButton { icon: "power_settings_new"; tooltip: "Shut down"; iconColor: Theme.danger; onClicked: Quickshell.execDetached(["systemctl", "poweroff"]) }
            }

            // Footer status
            RowLayout {
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 34 }
                spacing: 18
                LogoMark { size: 18 }
                Label { text: "solace"; role: "display"; dim: true }
                Icon { visible: Hardware.hasBattery; name: Hardware.batteryIcon; rotation: 90; size: 16; color: Theme.dim; fill: 1 }
                Label { visible: Hardware.hasBattery; text: Math.round(Hardware.batteryLevel * 100) + "%"; dim: true; font.pixelSize: 12 }
            }
        }
    }
}
