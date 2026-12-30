import QtQuick
import Quickshell.Services.Mpris
import "../Theme.js" as Theme

// Active MPRIS player. Prefers a real player over playerctld's proxy entry,
// and among real players prefers the one that is currently playing.
Item {
    id: root

    readonly property var player: {
        var all = Mpris.players.values
        if (!all || all.length === 0)
            return null

        var real = all.filter(function(candidate) {
            return String(candidate.dbusName || "").toLowerCase().indexOf("playerctld") === -1
        })
        var candidates = real.length > 0 ? real : all

        for (var i = 0; i < candidates.length; i++) {
            if (candidates[i].isPlaying)
                return candidates[i]
        }
        return candidates[0]
    }

    readonly property bool hasMedia: {
        if (!player)
            return false
        return String(player.trackTitle || "").length > 0 || player.isPlaying
    }

    readonly property string title: player && String(player.trackTitle || "").length > 0
                                    ? player.trackTitle : "未知曲目"
    readonly property string artist: player && player.trackArtist ? player.trackArtist : ""
    readonly property string album: player && player.trackAlbum ? player.trackAlbum : ""
    readonly property string sourceName: player && player.identity ? player.identity : ""
    readonly property string artUrl: player && player.trackArtUrl ? String(player.trackArtUrl) : ""

    readonly property bool isPlaying: player ? player.isPlaying : false
    readonly property bool canGoNext: player ? player.canGoNext : false
    readonly property bool canGoPrevious: player ? player.canGoPrevious : false
    readonly property bool canSeek: player ? (player.canSeek && player.length > 0) : false
    readonly property real position: player ? player.position : 0
    readonly property real length: player ? player.length : 0
    readonly property real progress: length > 0 ? Theme.clamp(position / length, 0, 1) : 0

    readonly property string albumLine: {
        var pieces = []
        if (artist.length > 0)
            pieces.push(artist)
        if (album.length > 0)
            pieces.push(album)
        if (pieces.length === 0)
            return "未知艺术家"
        return pieces.join("  ·  ")
    }

    function toggle() {
        if (player)
            player.togglePlaying()
    }

    function next() {
        if (player)
            player.next()
    }

    function previous() {
        if (player)
            player.previous()
    }

    function seek(ratio) {
        if (!player || !player.canSeek || !(player.length > 0))
            return
        try {
            player.position = Theme.clamp(ratio, 0, 1) * player.length
        } catch (error) {
            // Some players advertise seek support but reject writes.
        }
    }

    function raise() {
        if (player && player.canRaise)
            player.raise()
    }
}
