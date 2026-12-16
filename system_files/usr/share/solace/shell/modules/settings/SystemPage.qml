import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Updates & snapshots: the bootc timeline, update, roll back, auto-stage.
ColumnLayout {
    id: page
    spacing: 10
    Component.onCompleted: Snapshots.refresh()
    SettingHeading { eyebrow: "Updates & snapshots"; title: "Atomic, and always reversible" }

    // Snapshot timeline
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: timeline.implicitHeight + 28
        radius: Theme.rMd
        color: Theme.alpha(Theme.elev2, 0.55)
        border.width: 1; border.color: Theme.borderSoft
        ColumnLayout {
            id: timeline
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 0
            Repeater {
                model: [
                    { d: Snapshots.staged, tag: "staged · applies on reboot", color: Theme.accent },
                    { d: Snapshots.booted, tag: "running now", color: Theme.accent2 },
                    { d: Snapshots.fallback, tag: "fallback · Super+Shift+R", color: Theme.dim }
                ].filter(x => x.d)
                delegate: RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 14
                    Item {
                        implicitWidth: 14; implicitHeight: 46
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 2; height: parent.height; color: Theme.border }
                        Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: parent.parent.modelData.color; border.width: 3; border.color: Theme.elev }
                    }
                    Label { text: "snapshot " + Snapshots.snapNo(parent.modelData.d); role: "mono"; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Label { text: parent.modelData.tag; dim: true; font.pixelSize: 12 }
                    Item { Layout.fillWidth: true }
                    Label { text: Snapshots.when(parent.modelData.d); role: "mono"; dim: true; font.pixelSize: 11 }
                }
            }
        }
    }

    // Update waiting
    Rectangle {
        visible: Updates.state === "available" && !Updates.active && !Snapshots.staged
        Layout.fillWidth: true
        implicitHeight: availRow.implicitHeight + 24
        radius: Theme.rMd
        color: Theme.accentSoft
        border.width: 1; border.color: Theme.alpha(Theme.accent, 0.4)
        RowLayout {
            id: availRow
            anchors { fill: parent; margins: 12; leftMargin: 16 }
            spacing: 12
            Icon { name: "system_update_alt"; color: Theme.accent; size: 22 }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 1
                Label { text: "Solace " + (Updates.version || "update") + " is available"; font.weight: Font.DemiBold }
                Label { text: "Downloads in the background. Restart whenever suits you."; dim: true; font.pixelSize: 12 }
            }
            SettingButton { text: "Download"; primary: true; enabled_: !Snapshots.busy; onClicked: Updates.start() }
        }
    }

    // Live progress
    ColumnLayout {
        visible: Updates.active || Snapshots.running === "update"
        Layout.fillWidth: true
        spacing: 6
        RowLayout {
            Label { text: (Updates.phase || "Checking") + "…"; font.weight: Font.Medium }
            Item { Layout.fillWidth: true }
            Label {
                role: "mono"; dim: true; font.pixelSize: 11
                text: Updates.bytesTotal > 0 ? Updates.size(Updates.bytes) + " / " + Updates.size(Updates.bytesTotal) + "  ·  " + Math.round(Updates.fraction * 100) + "%" : ""
            }
        }
        ProgressLine { Layout.fillWidth: true; value: Updates.fraction }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        SettingButton { text: Snapshots.busy ? "Working…" : Updates.state === "available" ? "Download update" : "Check for updates"; primary: true; enabled_: !Snapshots.busy; onClicked: Snapshots.update() }
        SettingButton { text: "Roll back…"; enabled_: !!Snapshots.fallback && !Snapshots.busy; onClicked: { Ui.closeAll(); Ui.rollbackOpen = true; } }
        SettingButton { text: "Reboot to apply"; visible: !!Snapshots.staged; onClicked: Snapshots.reboot() }
    }

    Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.pixelSize: 12
        visible: text.length > 0
        color: Snapshots.lastError ? Theme.danger : Snapshots.staged ? Theme.accent : Theme.dim
        text: Snapshots.busy ? "Downloading the latest snapshot. This can take a few minutes; keep working."
            : Snapshots.lastError ? Snapshots.lastError
            : Snapshots.staged ? "Snapshot " + Snapshots.snapNo(Snapshots.staged) + " is ready. Reboot to switch to it."
            : Snapshots.lastAction === "update" ? "You're on the latest snapshot."
            : Updates.checked > 0 ? "Last checked " + Qt.formatDateTime(new Date(Updates.checked * 1000), "MMM d, h:mm ap") + ". Solace checks every few hours."
            : ""
    }
    // the raw error under the plain-words reason, small and selectable for bug reports
    TextEdit {
        Layout.fillWidth: true
        visible: !Snapshots.busy && !!Snapshots.lastError && Snapshots.lastDetail.length > 0
        readOnly: true; selectByMouse: true
        wrapMode: Text.WrapAnywhere
        font.family: Theme.fontMono; font.pixelSize: 11
        color: Theme.dim
        text: Snapshots.lastDetail
    }

    SettingRow {
        title: "Auto-stage updates overnight"
        sub: "Downloads the next snapshot around 03:30. Solace never reboots on its own."
        Toggle {
            checked: Settings.opts.autoStage
            onToggled: v => { Settings.opts.autoStage = v; Snapshots.setAutoStage(v); }
        }
    }
}
