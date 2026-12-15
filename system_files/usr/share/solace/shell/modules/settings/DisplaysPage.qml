import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.widgets

// Resolution, refresh rate and scale per monitor. Changes apply live; a
// resolution change asks for confirmation and reverts by itself after 15 s.
ColumnLayout {
    id: page
    spacing: 12
    Component.onCompleted: Displays.refresh()

    // Pending confirmation after a mode change.
    property string pendingOutput: ""
    property string previousMode: ""
    property int countdown: 0
    Timer {
        interval: 1000; repeat: true
        running: page.countdown > 0
        onTriggered: { page.countdown -= 1; if (page.countdown === 0) page.revert(); }
    }
    function changeMode(out, mode) {
        if (!pendingOutput) { pendingOutput = out.name; previousMode = out.current; }
        Displays.set(out.name, "mode", mode);
        countdown = 15;
    }
    function keep() { pendingOutput = ""; countdown = 0; }
    function revert() {
        if (pendingOutput && previousMode) Displays.set(pendingOutput, "mode", previousMode);
        pendingOutput = ""; countdown = 0;
    }

    function sizes(out) {
        const seen = {};
        const list = [];
        for (const m of out.modes) {
            const key = m.w + "x" + m.h;
            if (seen[key]) continue;
            seen[key] = true;
            list.push({ value: key, label: m.w + " × " + m.h, sub: out.modes.some(x => x.preferred && x.w === m.w && x.h === m.h) ? "recommended" : "", px: m.w * m.h });
        }
        return list.sort((a, b) => b.px - a.px);
    }
    function rates(out, size) {
        return out.modes.filter(m => m.w + "x" + m.h === size).sort((a, b) => b.hz - a.hz)
            .map(m => ({ value: m.id, label: m.hz.toFixed(m.hz % 1 ? 2 : 0) + " Hz" }));
    }
    function sizeOf(modeId) { return (modeId || "").split("@")[0]; }

    SettingHeading { eyebrow: "Displays"; title: "Screens" }

    Rectangle {
        visible: page.countdown > 0
        Layout.fillWidth: true
        implicitHeight: confirmRow.implicitHeight + 24
        radius: Theme.rMd
        color: Theme.accentSoft
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.4)
        RowLayout {
            id: confirmRow
            anchors { fill: parent; margins: 12; leftMargin: 16 }
            spacing: 10
            Icon { name: "desktop_windows"; color: Theme.accent; size: 20 }
            Label { Layout.fillWidth: true; text: "Keep this resolution? Reverting in " + page.countdown + " s."; font.weight: Font.Medium; wrapMode: Text.Wrap }
            SettingButton { text: "Revert"; onClicked: page.revert() }
            SettingButton { text: "Keep"; primary: true; onClicked: page.keep() }
        }
    }

    SettingGroup {
        title: "Night light"
        SettingRow {
            inGroup: true
            icon: "nightlight"
            title: "Night light"
            sub: "Warmer colours from sunset to sunrise (" + NightLight.hhmm(Settings.opts.sunset) + " – " + NightLight.hhmm(Settings.opts.sunrise) + ", set in Appearance). Easier on the eyes at night."
            Toggle { checked: Settings.opts.nightLight; onToggled: v => Settings.opts.nightLight = v }
        }
        RowLayout {
            visible: Settings.opts.nightLight
            Layout.fillWidth: true
            Layout.margins: 14
            Layout.leftMargin: 50
            spacing: 12
            Label { text: "Warmth"; Layout.preferredWidth: 90 }
            SliderRow {
                Layout.fillWidth: true
                icon: "thermostat"
                // 6000 K (barely) … 3000 K (very warm)
                value: (6000 - Settings.opts.nightLightTemp) / 3000
                onMoved: v => Settings.opts.nightLightTemp = Math.round((6000 - v * 3000) / 100) * 100
            }
            Label { Layout.preferredWidth: 56; horizontalAlignment: Text.AlignRight; role: "mono"; dim: true; text: Settings.opts.nightLightTemp + " K" }
        }
    }

    SettingRow {
        visible: Displays.outputs.length === 0
        icon: "desktop_windows"
        title: "Reading displays…"
    }

    Repeater {
        model: Displays.outputs
        SettingGroup {
            id: grp
            required property var modelData
            title: modelData.label + (Displays.outputs.length > 1 ? " · " + modelData.name : "")
            SettingRow {
                inGroup: true
                icon: "aspect_ratio"
                title: "Resolution"
                Picker {
                    buttonWidth: 220
                    model: page.sizes(grp.modelData)
                    value: page.sizeOf(grp.modelData.current)
                    onPicked: v => { const best = page.rates(grp.modelData, v)[0]; if (best) page.changeMode(grp.modelData, best.value); }
                }
            }
            SettingRow {
                inGroup: true
                icon: "speed"
                title: "Refresh rate"
                visible: page.rates(grp.modelData, page.sizeOf(grp.modelData.current)).length > 1
                Picker {
                    buttonWidth: 220
                    model: page.rates(grp.modelData, page.sizeOf(grp.modelData.current))
                    value: grp.modelData.current
                    onPicked: v => page.changeMode(grp.modelData, v)
                }
            }
            SettingRow {
                inGroup: true
                icon: "zoom_in"
                title: "Scale"
                sub: "Makes text and windows larger on high-resolution screens."
                Segmented {
                    model: [1, 1.25, 1.5, 1.75, 2].map(s => ({ value: s, label: Math.round(s * 100) + "%" }))
                    value: Math.round(grp.modelData.scale * 100) / 100
                    onPicked: v => Displays.set(grp.modelData.name, "scale", v)
                }
            }
        }
    }
}
