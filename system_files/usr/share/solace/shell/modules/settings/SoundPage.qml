import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.widgets

// Output and input devices, volumes, and per-app volume, via PipeWire.
ColumnLayout {
    id: page
    spacing: 12

    readonly property var nodes: Pipewire.nodes.values
    readonly property var sinks: nodes.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: nodes.filter(n => n.audio && !n.isSink && !n.isStream && !(n.name || "").endsWith(".monitor"))
    // apps playing sound (playback streams feed a sink; recording streams are excluded)
    readonly property var streams: nodes.filter(n => n.audio && n.isStream && n.isSink)
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    PwObjectTracker { objects: page.sinks.concat(page.sources, page.streams) }

    function label(n) { return n.description || n.nickname || n.name; }
    function appName(n) { const p = n.properties || {}; return p["application.name"] || p["media.name"] || label(n); }
    function pct(v) { return Math.round((v ?? 0) * 100) + "%"; }

    SettingHeading { eyebrow: "Sound"; title: "Output & input" }

    SettingRow {
        visible: !Pipewire.ready || page.sinks.length === 0
        icon: "volume_off"
        title: Pipewire.ready ? "No sound devices found" : "Connecting to the sound system…"
        sub: Pipewire.ready ? "Check that speakers or headphones are connected. In a VM, enable audio in the VM settings." : ""
    }

    SettingGroup {
        visible: page.sinks.length > 0
        title: "Output"
        SettingRow {
            inGroup: true
            icon: "speaker"
            title: "Output device"
            Picker {
                buttonWidth: 300
                model: page.sinks.map(n => ({ value: n.name, label: page.label(n) }))
                value: page.sink?.name ?? ""
                onPicked: v => Pipewire.preferredDefaultAudioSink = page.sinks.find(n => n.name === v)
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 14
            Layout.topMargin: 4
            RowLayout {
                SliderRow {
                    Layout.fillWidth: true
                    icon: page.sink?.audio?.muted ? "volume_off" : "volume_up"
                    value: page.sink?.audio?.volume ?? 0
                    onMoved: v => { if (page.sink?.audio) { page.sink.audio.muted = false; page.sink.audio.volume = v; } }
                    onIconClicked: if (page.sink?.audio) page.sink.audio.muted = !page.sink.audio.muted
                }
                Label { Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight; role: "mono"; dim: true; text: page.sink?.audio?.muted ? "muted" : page.pct(page.sink?.audio?.volume) }
            }
        }
    }

    SettingGroup {
        visible: page.sources.length > 0
        title: "Input"
        SettingRow {
            inGroup: true
            icon: "mic"
            title: "Microphone"
            Picker {
                buttonWidth: 300
                model: page.sources.map(n => ({ value: n.name, label: page.label(n) }))
                value: page.source?.name ?? ""
                onPicked: v => Pipewire.preferredDefaultAudioSource = page.sources.find(n => n.name === v)
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: 14
            Layout.topMargin: 4
            RowLayout {
                SliderRow {
                    Layout.fillWidth: true
                    icon: page.source?.audio?.muted ? "mic_off" : "mic"
                    value: page.source?.audio?.volume ?? 0
                    onMoved: v => { if (page.source?.audio) { page.source.audio.muted = false; page.source.audio.volume = v; } }
                    onIconClicked: if (page.source?.audio) page.source.audio.muted = !page.source.audio.muted
                }
                Label { Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight; role: "mono"; dim: true; text: page.source?.audio?.muted ? "muted" : page.pct(page.source?.audio?.volume) }
            }
        }
    }

    SettingGroup {
        visible: page.streams.length > 0
        title: "Apps"
        Repeater {
            model: page.streams
            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                Layout.margins: 14
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                spacing: 4
                Label { text: page.appName(modelData); font.weight: Font.Medium }
                SliderRow {
                    Layout.fillWidth: true
                    icon: modelData.audio.muted ? "volume_off" : "graphic_eq"
                    value: modelData.audio.volume
                    onMoved: v => { modelData.audio.muted = false; modelData.audio.volume = v; }
                    onIconClicked: modelData.audio.muted = !modelData.audio.muted
                }
            }
        }
    }
}
