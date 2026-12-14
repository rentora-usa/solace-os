import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Which app opens links, folders, text, images and archives.
ColumnLayout {
    id: page
    spacing: 12
    Component.onCompleted: DefaultApps.refresh()

    SettingHeading { eyebrow: "Default apps"; title: "Open with"; intro: "Install more with `solace install <app>`, and they appear in these lists." }

    SettingGroup {
        Repeater {
            model: DefaultApps.kinds
            SettingRow {
                required property var modelData
                inGroup: true
                icon: modelData.icon
                title: modelData.label
                Picker {
                    buttonWidth: 240
                    readonly property var options: DefaultApps.candidates(modelData)
                    model: options
                    value: DefaultApps.current[modelData.id] ?? ""
                    placeholder: options.length ? "Choose…" : "No apps installed"
                    onPicked: v => DefaultApps.set(modelData.id, v)
                }
            }
        }
        SettingRow {
            inGroup: true
            icon: "terminal"
            title: "Terminal"
            sub: "kitty, opened with Super+Enter"
        }
    }
}
