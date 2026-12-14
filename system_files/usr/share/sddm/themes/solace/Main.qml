import QtQuick
import QtQuick.Layouts

// Solace login. Uses the Night palette from the Solace site, with the same
// glows and type as the desktop, so login → desktop feels like one surface.
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#10151a"

    readonly property color elev: "#171e26"
    readonly property color elev2: "#1e2731"
    readonly property color text: "#edf0f2"
    readonly property color dim: "#93a0ab"
    readonly property color border: Qt.rgba(1, 1, 1, 0.09)
    readonly property color accent: "#e7a94c"
    readonly property color accent2: "#4fb7b3"
    readonly property color ink: "#241a08"
    readonly property color danger: "#ec6a5e"

    // On a fresh install there is no "last user" yet, so fall back to the
    // first account on the machine (the one created in the installer).
    property string user: userModel.lastUser
    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string error: ""
    property bool busy: false

    Repeater {
        model: userModel
        delegate: Item {
            required property int index
            required property string name
            Component.onCompleted: if (index === 0 && root.user.length === 0) root.user = name
        }
    }

    // Start typing in whichever field still needs something.
    Component.onCompleted: Qt.callLater(() => (root.user.length ? password : userInput).forceActiveFocus())

    function login() {
        if (busy) return;
        if (root.user.trim().length === 0) {
            error = "Type your username first";
            userInput.forceActiveFocus();
            shake.restart();
            return;
        }
        if (password.text.length === 0) {
            error = "Type your password";
            password.forceActiveFocus();
            return;
        }
        busy = true;
        error = "";
        sddm.login(root.user.trim(), password.text, session);
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.error = "That password didn't work";
            password.text = "";
            shake.restart();
        }
        function onLoginSucceeded() { root.busy = false; }
    }

    // ------------------------------------------------------------------ backdrop
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#141b21" }
            GradientStop { position: 1; color: "#10151a" }
        }
    }
    Rectangle {
        width: parent.width * 0.9; height: width
        radius: width / 2
        x: parent.width * 0.22 - width / 2; y: parent.height * 0.30 - height / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(231 / 255, 169 / 255, 76 / 255, 0.10) }
            GradientStop { position: 0.5; color: Qt.rgba(231 / 255, 169 / 255, 76 / 255, 0.03) }
            GradientStop { position: 1.0; color: "transparent" }
        }
        opacity: 0.9
    }
    Rectangle {
        width: parent.width * 0.8; height: width
        radius: width / 2
        x: parent.width * 0.80 - width / 2; y: parent.height * 0.62 - height / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(79 / 255, 183 / 255, 179 / 255, 0.04) }
            GradientStop { position: 1.0; color: Qt.rgba(79 / 255, 183 / 255, 179 / 255, 0.08) }
        }
        opacity: 0.8
    }

    // ------------------------------------------------------------------ clock
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    ColumnLayout {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -30
        spacing: 6

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(root.now, "dddd, MMMM d").toUpperCase()
            color: root.accent
            font.family: "JetBrains Mono"; font.pixelSize: 13; font.letterSpacing: 1.6
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(root.now, "h:mm")
            color: root.text
            font.family: "Space Grotesk"; font.pixelSize: 112; font.weight: Font.Bold; font.letterSpacing: -4
        }

        // User chip
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 26
            implicitWidth: userRow.implicitWidth + 28
            implicitHeight: 44
            radius: 22
            color: Qt.rgba(1, 1, 1, 0.04)
            border.width: 1; border.color: root.border
            RowLayout {
                id: userRow
                anchors.centerIn: parent
                spacing: 10
                Rectangle {
                    implicitWidth: 28; implicitHeight: 28; radius: 14
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: root.accent }
                        GradientStop { position: 1; color: root.accent2 }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: root.user.length ? root.user[0].toUpperCase() : "?"
                        color: root.ink
                        font.family: "Space Grotesk"; font.pixelSize: 14; font.weight: Font.Bold
                    }
                }
                TextInput {
                    id: userInput
                    text: root.user
                    color: root.text
                    width: Math.max(110, contentWidth)
                    font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Medium
                    onTextEdited: root.user = text
                    onAccepted: password.forceActiveFocus()
                    KeyNavigation.tab: password
                    selectByMouse: true
                    Text {
                        visible: userInput.text.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Username"
                        color: root.dim
                        font: userInput.font
                    }
                }
            }
        }

        // Password
        Rectangle {
            id: field
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            implicitWidth: 320; implicitHeight: 50
            radius: 25
            color: Qt.rgba(23 / 255, 30 / 255, 38 / 255, 0.9)
            border.width: 1
            border.color: root.error.length ? root.danger : password.activeFocus ? Qt.rgba(231 / 255, 169 / 255, 76 / 255, 0.6) : root.border

            property real s: 0
            transform: Translate { x: Math.sin(field.s * Math.PI * 6) * 10 * (1 - field.s) }
            NumberAnimation on s { id: shake; running: false; from: 0; to: 1; duration: 420 }

            RowLayout {
                anchors { fill: parent; leftMargin: 22; rightMargin: 8 }
                spacing: 10
                TextInput {
                    id: password
                    Layout.fillWidth: true
                    focus: true
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    color: root.text
                    font.family: "Inter"; font.pixelSize: 16; font.letterSpacing: 2
                    onAccepted: root.login()
                    Text {
                        visible: password.text.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.busy ? "Signing in…" : "Password"
                        color: root.dim
                        font.family: "Inter"; font.pixelSize: 15; font.letterSpacing: 0
                    }
                    Component.onCompleted: forceActiveFocus()
                }
                Rectangle {
                    implicitWidth: 34; implicitHeight: 34; radius: 17
                    color: root.accent
                    opacity: password.text.length ? 1 : 0.35
                    Text { anchors.centerIn: parent; text: "arrow_forward"; font.family: "Material Symbols Rounded"; font.pixelSize: 18; color: root.ink }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.login() }
                }
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            text: root.error
            color: root.danger
            font.family: "Inter"; font.pixelSize: 12
        }
    }

    // ------------------------------------------------------------------ footer
    RowLayout {
        anchors { left: parent.left; bottom: parent.bottom; margins: 32 }
        spacing: 10
        Image { source: "logo.png"; sourceSize.width: 22; sourceSize.height: 22 }
        Text { text: "solace"; color: root.dim; font.family: "Space Grotesk"; font.pixelSize: 15; font.weight: Font.DemiBold }
        Text {
            text: "· " + (sessionModel.data(sessionModel.index(root.session, 0), Qt.UserRole + 4) || "Solace")
            color: Qt.rgba(147 / 255, 160 / 255, 171 / 255, 0.6)
            font.family: "Inter"; font.pixelSize: 12
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.session = (root.session + 1) % Math.max(1, sessionModel.rowCount())
            }
        }
    }
    RowLayout {
        anchors { right: parent.right; bottom: parent.bottom; margins: 26 }
        spacing: 6
        Repeater {
            model: [
                { icon: "bedtime", ok: sddm.canSuspend, act: () => sddm.suspend() },
                { icon: "restart_alt", ok: sddm.canReboot, act: () => sddm.reboot() },
                { icon: "power_settings_new", ok: sddm.canPowerOff, act: () => sddm.powerOff() }
            ]
            delegate: Rectangle {
                required property var modelData
                visible: modelData.ok
                implicitWidth: 38; implicitHeight: 38; radius: 10
                color: pm.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
                Text { anchors.centerIn: parent; text: parent.modelData.icon; font.family: "Material Symbols Rounded"; font.pixelSize: 20; color: root.dim }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.act() }
            }
        }
    }
}
