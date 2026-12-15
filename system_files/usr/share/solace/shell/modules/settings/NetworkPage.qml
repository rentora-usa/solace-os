import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.services
import qs.widgets

// Wi-Fi and wired networking through NetworkManager.
ColumnLayout {
    id: page
    spacing: 12

    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.filter(d => d.type === DeviceType.Wired)
    readonly property var networks: wifi ? wifi.networks.values.slice()
        .filter(n => n.name && n.name.length)
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
    property string expanded: ""   // network asking for a password
    property string failure: ""

    // Scan while the page is open.
    Component.onCompleted: if (wifi) wifi.scannerEnabled = true
    Component.onDestruction: if (wifi) wifi.scannerEnabled = false

    function bars(s) { return s > 0.75 ? "network_wifi" : s > 0.5 ? "network_wifi_3_bar" : s > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar"; }
    function secured(n) { return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe; }
    function failText(r) {
        return r === ConnectionFailReason.NoSecrets || r === ConnectionFailReason.WifiAuthTimeout ? "Wrong password, or the network didn't answer. Try again."
             : r === ConnectionFailReason.WifiNetworkLost ? "The network went out of range."
             : "Couldn't connect to that network.";
    }

    SettingHeading { eyebrow: "Network"; title: "Wi-Fi & Ethernet" }

    SettingRow {
        icon: "wifi"
        title: "Wi-Fi"
        sub: !page.wifi ? "No Wi-Fi hardware found" : !Networking.wifiHardwareEnabled ? "Turned off by a hardware switch" : ""
        Toggle {
            visible: !!page.wifi
            checked: Networking.wifiEnabled
            onToggled: v => Networking.wifiEnabled = v
        }
    }

    Label {
        visible: page.failure.length > 0
        Layout.fillWidth: true
        text: page.failure
        color: Theme.danger
        wrapMode: Text.Wrap
    }

    SettingGroup {
        visible: !!page.wifi && Networking.wifiEnabled
        title: page.networks.length ? "Networks" : "Searching for networks…"
        Repeater {
            model: page.networks
            ColumnLayout {
                id: net
                required property var modelData
                Layout.fillWidth: true
                spacing: 0
                Connections {
                    target: net.modelData
                    function onConnectionFailed(reason) { page.failure = page.failText(reason); page.expanded = net.modelData.name; }
                }
                SettingRow {
                    inGroup: true
                    icon: page.bars(net.modelData.signalStrength)
                    title: net.modelData.name
                    sub: net.modelData.connected ? "Connected"
                       : net.modelData.stateChanging ? "Connecting…"
                       : net.modelData.known ? "Saved"
                       : page.secured(net.modelData) ? "Secured" : "Open"
                    Icon { visible: page.secured(net.modelData) && !net.modelData.connected; name: "lock"; size: 15; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                    SettingButton {
                        visible: net.modelData.known && !net.modelData.connected
                        text: "Forget"
                        onClicked: net.modelData.forget()
                    }
                    SettingButton {
                        text: net.modelData.connected ? "Disconnect" : "Connect"
                        primary: !net.modelData.connected
                        enabled_: !net.modelData.stateChanging
                        onClicked: {
                            page.failure = "";
                            if (net.modelData.connected) net.modelData.disconnect();
                            else if (net.modelData.known || !page.secured(net.modelData)) net.modelData.connect();
                            else { page.expanded = page.expanded === net.modelData.name ? "" : net.modelData.name; Qt.callLater(pw.focusInput); }
                        }
                    }
                }
                RowLayout {
                    visible: page.expanded === net.modelData.name && !net.modelData.connected
                    Layout.fillWidth: true
                    Layout.leftMargin: 50
                    Layout.rightMargin: 14
                    Layout.bottomMargin: 12
                    spacing: 8
                    TextBox {
                        id: pw
                        Layout.fillWidth: true
                        password: true
                        icon: "key"
                        placeholder: "Password for " + net.modelData.name
                        onAccepted: join.clicked()
                    }
                    SettingButton {
                        id: join
                        text: "Join"
                        primary: true
                        enabled_: pw.text.length >= 8
                        onClicked: { page.failure = ""; net.modelData.connectWithPsk(pw.text); pw.text = ""; page.expanded = ""; }
                    }
                }
            }
        }
    }

    SettingGroup {
        visible: page.wired.length > 0
        title: "Ethernet"
        Repeater {
            model: page.wired
            SettingRow {
                required property var modelData
                inGroup: true
                icon: "lan"
                title: modelData.name || "Ethernet"
                sub: modelData.connected ? "Connected" + (modelData.linkSpeed ? " · " + modelData.linkSpeed + " Mb/s" : "")
                   : modelData.hasLink ? "Cable plugged in, not connected" : "Cable unplugged"
            }
        }
    }

    SettingRow {
        icon: "settings_ethernet"
        title: "Advanced connection settings"
        sub: "VPNs, static IP addresses, proxies and hidden networks"
        SettingButton { text: "Open"; icon: "open_in_new"; onClicked: { Quickshell.execDetached(["nm-connection-editor"]); Ui.settingsOpen = false; } }
    }

    // Shared folders on other computers and NAS boxes (Windows shares, Samba, WebDAV, SFTP)
    SettingGroup {
        title: "Network drives"
        SettingRow {
            inGroup: true
            icon: "lan"
            title: "Browse the network"
            sub: "Computers and drives sharing files on this network."
            SettingButton { text: "Open"; icon: "open_in_new"; onClicked: { Quickshell.execDetached(["nautilus", "network:///"]); Ui.settingsOpen = false; } }
        }
        SettingRow {
            inGroup: true
            icon: "dns"
            title: "Connect to a server"
            sub: "For example smb://nas.local/photos or sftp://me@server. It opens in Files and asks for a password if it needs one."
            RowLayout {
                spacing: 6
                TextBox { id: serverBox; implicitWidth: 230; placeholder: "smb://server/share"; onAccepted: connectBtn.clicked() }
                SettingButton {
                    id: connectBtn
                    text: "Connect"
                    enabled_: serverBox.text.trim().length > 3
                    onClicked: {
                        let a = serverBox.text.trim();
                        if (!/^[a-z]+:\/\//.test(a)) a = "smb://" + a.replace(/^\\\\/, "").replace(/\\/g, "/");
                        Quickshell.execDetached(["nautilus", a]);
                        Ui.settingsOpen = false;
                    }
                }
            }
        }
    }
}
