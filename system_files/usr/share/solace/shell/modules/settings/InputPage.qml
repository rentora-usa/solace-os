import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Keyboard layouts and repeat, mouse and touchpad. Written to niri live.
ColumnLayout {
    id: page
    spacing: 12

    readonly property var layouts: String(Settings.opts.keyboardLayouts || "us").split(",").map(s => s.trim()).filter(s => s)
    function setLayouts(list) { Settings.opts.keyboardLayouts = (list.length ? list : ["us"]).join(","); }

    // Only the layout-switch option (grp:*) is managed here; other xkb options are kept.
    readonly property string switchOpt: (String(Settings.opts.keyboardOptions || "").split(",").find(o => o.startsWith("grp:")) ?? "grp:alt_shift_toggle")
    function setSwitch(opt) {
        const rest = String(Settings.opts.keyboardOptions || "").split(",").filter(o => o && !o.startsWith("grp:"));
        Settings.opts.keyboardOptions = [...rest, opt].join(",");
    }

    SettingHeading { eyebrow: "Keyboard & mouse"; title: "Input" }

    SettingGroup {
        title: "Keyboard layouts"
        Repeater {
            model: page.layouts
            SettingRow {
                required property string modelData
                required property int index
                inGroup: true
                icon: "keyboard"
                title: Keymaps.labelFor(modelData)
                sub: index === 0 ? "Default" : ""
                IconButton { visible: index > 0; icon: "arrow_upward"; onClicked: { const l = page.layouts.slice(); l.splice(index, 1); l.unshift(modelData); page.setLayouts(l); } }
                IconButton { visible: page.layouts.length > 1; icon: "close"; onClicked: { const l = page.layouts.slice(); l.splice(index, 1); page.setLayouts(l); } }
            }
        }
        SettingRow {
            inGroup: true
            icon: "add"
            title: "Add a layout"
            Picker {
                buttonWidth: 260
                searchable: true
                placeholder: "Search layouts…"
                model: Keymaps.layouts.filter(l => !page.layouts.includes(l.value))
                onPicked: v => page.setLayouts(page.layouts.concat([v]))
            }
        }
        SettingRow {
            inGroup: true
            visible: page.layouts.length > 1
            icon: "swap_horiz"
            title: "Switch layouts with"
            Segmented {
                model: [
                    { value: "grp:alt_shift_toggle", label: "Alt+Shift" },
                    { value: "grp:ctrl_shift_toggle", label: "Ctrl+Shift" },
                    { value: "grp:caps_toggle", label: "Caps Lock" }
                ]
                value: page.switchOpt
                onPicked: v => page.setSwitch(v)
            }
        }
    }

    SettingGroup {
        title: "Typing"
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 14
            spacing: 10
            RowLayout {
                Label { Layout.preferredWidth: 150; text: "Repeat delay" }
                SliderRow {
                    Layout.fillWidth: true
                    icon: "timer"
                    value: (Settings.opts.repeatDelay - 150) / 850
                    onMoved: v => Settings.opts.repeatDelay = Math.round(150 + v * 850)
                }
                Label { Layout.preferredWidth: 64; horizontalAlignment: Text.AlignRight; role: "mono"; dim: true; text: Settings.opts.repeatDelay + " ms" }
            }
            RowLayout {
                Label { Layout.preferredWidth: 150; text: "Repeat speed" }
                SliderRow {
                    Layout.fillWidth: true
                    icon: "fast_forward"
                    value: (Settings.opts.repeatRate - 10) / 70
                    onMoved: v => Settings.opts.repeatRate = Math.round(10 + v * 70)
                }
                Label { Layout.preferredWidth: 64; horizontalAlignment: Text.AlignRight; role: "mono"; dim: true; text: Settings.opts.repeatRate + "/s" }
            }
            TextBox { Layout.fillWidth: true; icon: "edit"; placeholder: "Type here to test" }
        }
    }

    SettingGroup {
        title: "Mouse"
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 14
            RowLayout {
                Label { Layout.preferredWidth: 150; text: "Pointer speed" }
                SliderRow {
                    Layout.fillWidth: true
                    icon: "mouse"
                    value: (Settings.opts.mouseSpeed + 1) / 2
                    onMoved: v => Settings.opts.mouseSpeed = Math.round((v * 2 - 1) * 20) / 20
                }
            }
        }
        SettingRow {
            inGroup: true
            title: "Pointer acceleration"
            sub: "Moving faster carries the pointer further. Off is better for precise work and games."
            Toggle { checked: Settings.opts.mouseAccel; onToggled: v => Settings.opts.mouseAccel = v }
        }
        SettingRow {
            inGroup: true
            title: "Natural scrolling"
            sub: "Content moves with your fingers, like a phone."
            Toggle { checked: Settings.opts.mouseNatural; onToggled: v => Settings.opts.mouseNatural = v }
        }
    }

    SettingGroup {
        title: "Touchpad"
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 14
            RowLayout {
                Label { Layout.preferredWidth: 150; text: "Pointer speed" }
                SliderRow {
                    Layout.fillWidth: true
                    icon: "touch_app"
                    value: (Settings.opts.touchpadSpeed + 1) / 2
                    onMoved: v => Settings.opts.touchpadSpeed = Math.round((v * 2 - 1) * 20) / 20
                }
            }
        }
        SettingRow {
            inGroup: true
            title: "Tap to click"
            Toggle { checked: Settings.opts.touchpadTap; onToggled: v => Settings.opts.touchpadTap = v }
        }
        SettingRow {
            inGroup: true
            title: "Natural scrolling"
            Toggle { checked: Settings.opts.touchpadNatural; onToggled: v => Settings.opts.touchpadNatural = v }
        }
        SettingRow {
            inGroup: true
            title: "Ignore touchpad while typing"
            Toggle { checked: Settings.opts.touchpadDwt; onToggled: v => Settings.opts.touchpadDwt = v }
        }
    }

    SettingRow {
        icon: "ads_click"
        title: "Focus follows the pointer"
        sub: "Windows take keyboard focus when you point at them, without clicking."
        Toggle { checked: Settings.opts.focusFollowsMouse; onToggled: v => Settings.opts.focusFollowsMouse = v }
    }
}
