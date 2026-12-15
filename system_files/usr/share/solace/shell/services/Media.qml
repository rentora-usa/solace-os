pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The "current" media player (MPRIS): whichever is playing, else the most recent.
Singleton {
    id: root
    readonly property var players: Mpris.players.values
    property var lastActive: null
    readonly property var player: players.find(p => p.isPlaying) ?? (players.includes(lastActive) ? lastActive : players[0] ?? null)
    readonly property bool hasPlayer: !!player && !!player.trackTitle

    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property var modelData
            target: modelData
            function onIsPlayingChanged() { if (modelData.isPlaying) root.lastActive = modelData; }
        }
    }
    // MPRIS doesn't push position updates; ask for them while something plays.
    Timer {
        running: root.player?.isPlaying ?? false
        interval: 1000; repeat: true
        onTriggered: root.player.positionChanged()
    }
    function toggle() { if (player) player.isPlaying ? player.pause() : player.play(); }
    function time(s) {
        if (!Number.isFinite(s) || s < 0) return "0:00";
        const m = Math.floor(s / 60), r = Math.floor(s % 60);
        return m + ":" + (r < 10 ? "0" : "") + r;
    }
}
