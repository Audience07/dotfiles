import QtQuick
import Quickshell.Services.Pipewire
import "../Theme.js" as Theme

// Default PipeWire audio sink. PwObjectTracker is required before reading or
// writing the node's audio properties (volume / muted).
Item {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool available: audio !== null

    readonly property int volume: audio ? Math.round(Theme.clamp(audio.volume, 0, 1) * 100) : 0
    readonly property bool muted: audio ? audio.muted : false

    readonly property string sinkName: sink
                                     ? (sink.nickname || sink.description || sink.name || "音频输出")
                                     : "音频输出"

    readonly property string icon: {
        if (!available || muted || volume <= 0)
            return Theme.icons.volumeMute
        if (volume < 34)
            return Theme.icons.volumeLow
        if (volume < 67)
            return Theme.icons.volumeMedium
        return Theme.icons.volumeHigh
    }

    signal outputChanged()

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    Connections {
        target: root.audio

        function onVolumeChanged() {
            root.outputChanged()
        }

        function onMutedChanged() {
            root.outputChanged()
        }
    }

    function setVolume(percent) {
        if (!audio)
            return
        var value = Theme.clamp(percent, 0, 100)
        audio.volume = value / 100
        if (audio.muted && value > 0)
            audio.muted = false
    }

    function adjust(delta) {
        setVolume(volume + delta)
    }

    function toggleMute() {
        if (audio)
            audio.muted = !audio.muted
    }
}
