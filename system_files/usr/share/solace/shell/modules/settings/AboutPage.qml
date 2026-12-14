import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    spacing: 14
    Component.onCompleted: { DateTime.refresh(); SysInfo.refreshHardware(); }

    RowLayout {
        spacing: 18
        Layout.bottomMargin: 6
        LogoMark { size: 72 }
        ColumnLayout {
            spacing: 2
            Label { text: "Solace OS"; role: "display"; font.pixelSize: 30; font.weight: Font.Bold }
            Label { text: "An operating system that keeps pace with you."; dim: true }
        }
    }

    SettingGroup {
        title: "This computer"
        SettingRow {
            inGroup: true
            icon: "badge"
            title: "Name"
            sub: "How this computer appears on your network and to Bluetooth devices."
            TextBox { id: hostBox; implicitWidth: 200; text: DateTime.hostname; placeholder: "solace"; onAccepted: DateTime.setHostname(text) }
            SettingButton { text: "Rename"; enabled_: hostBox.text.trim().length > 0 && hostBox.text !== DateTime.hostname; onClicked: DateTime.setHostname(hostBox.text) }
        }
        Repeater {
            model: [
                ["memory", "Processor", SysInfo.cpu],
                ["memory_alt", "Memory", SysInfo.memory],
                ["hard_drive", "Storage", SysInfo.storage],
                ["developer_board", "Graphics", SysInfo.gpu]
            ].filter(r => r[2])
            SettingRow {
                required property var modelData
                inGroup: true
                icon: modelData[0]
                title: modelData[1]
                Label { text: modelData[2]; dim: true; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    Label { visible: DateTime.lastError.length > 0; text: DateTime.lastError; color: Theme.danger; Layout.fillWidth: true; wrapMode: Text.Wrap }

    SettingGroup {
        title: "Software"
        Repeater {
            model: [
                ["Version", SysInfo.version + " “" + SysInfo.codename + "”"],
                ["Snapshot", Snapshots.snapNo(Snapshots.booted)],
                ["Kernel", SysInfo.kernel],
                ["Base", "Fedora " + SysInfo.fedora + " (bootc)"],
                ["Desktop", "Solace shell · niri · Wayland"],
                ["License", "GPL-3.0"]
            ]
            SettingRow {
                required property var modelData
                inGroup: true
                title: modelData[0]
                Label { text: modelData[1]; role: "mono"; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    RowLayout {
        spacing: 8
        SettingButton { text: "Website"; icon: "language"; onClicked: Quickshell.execDetached(["xdg-open", "https://rentora-usa.github.io/solace-linux.github.io/"]) }
        SettingButton { text: "Help center"; icon: "help"; onClicked: Quickshell.execDetached(["xdg-open", "https://rentora-usa.github.io/solace-linux.github.io/help.html"]) }
        SettingButton { text: "Report a problem"; icon: "bug_report"; onClicked: Quickshell.execDetached(["xdg-open", "https://github.com/rentora-usa/solace-os/issues/new"]) }
    }
}
