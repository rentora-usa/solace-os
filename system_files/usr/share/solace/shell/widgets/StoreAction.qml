import QtQuick
import QtQuick.Layouts
import qs.services

// Install / Open / Update / Remove for one app, or its progress while it works.
Item {
    id: ab
    property var app: null
    property bool compact: false
    readonly property string id_: app?.id ?? ""
    readonly property bool installed: Store.isInstalled(id_)
    readonly property bool running: Store.activeId === id_ && Store.busy
    readonly property string waiting: running ? "" : Store.queued(id_)
    implicitWidth: running ? (compact ? 150 : 200) : row.implicitWidth
    implicitHeight: compact ? 28 : 36

    ColumnLayout {
        visible: ab.running || ab.waiting
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 4
        Label { text: ab.waiting ? "Waiting…" : ({ install: "Installing", remove: "Removing", update: "Updating" })[Store.activeKind] + (Store.fraction > 0 ? " · " + Math.round(Store.fraction * 100) + "%" : "…"); font.pixelSize: 11; dim: true }
        ProgressLine { Layout.fillWidth: true; value: ab.waiting ? 0 : (Store.fraction > 0 ? Store.fraction : -1) }
    }
    Row {
        id: row
        visible: !ab.running && !ab.waiting
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter
        SettingButton {
            visible: !ab.installed
            implicitHeight: ab.implicitHeight
            text: "Install"; icon: "download"; primary: true
            onClicked: Store.install(ab.id_)
        }
        SettingButton {
            visible: ab.installed && Store.hasUpdate(ab.id_)
            implicitHeight: ab.implicitHeight
            text: "Update"; icon: "system_update_alt"; primary: true
            onClicked: Store.update(ab.id_)
        }
        SettingButton {
            visible: ab.installed
            implicitHeight: ab.implicitHeight
            text: "Open"; icon: "open_in_new"
            onClicked: { Store.launch(ab.id_); Ui.storeOpen = false; }
        }
        SettingButton {
            visible: ab.installed && !ab.compact
            implicitHeight: ab.implicitHeight
            text: "Remove"; icon: "delete"; danger: true
            onClicked: Store.remove(ab.id_)
        }
    }
}
