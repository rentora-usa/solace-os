import QtQuick
import QtQuick.Layouts
import Quickshell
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
