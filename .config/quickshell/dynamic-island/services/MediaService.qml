import QtQuick
import Quickshell.Io
import "../Theme.js" as Theme

// Active media player via playerctl.
//
// 使用 playerctl 而不是 Quickshell.Services.Mpris：
// 后者会为常驻的灵动岛额外拉入约 35 MB 的私有内存，而这里只需要每秒一次
// 很轻的 playerctl 查询（无播放器时命令立即失败，几乎没有开销）。
Item {
    id: root

    property var current: null
    property var pendingPlayers: ({})
    property real seekGuardUntil: 0

    // 单独保存播放进度，避免元数据未变时每秒重建整个 current 对象。
    property real position: 0

    readonly property bool hasMedia: current
        ? (String(current.title || "").length > 0 || current.playing)
        : false
    readonly property string title: current && String(current.title || "").length > 0
                                     ? current.title : "未知曲目"
    readonly property string artist: current ? current.artist : ""
    readonly property string album: current ? current.album : ""
    readonly property string sourceName: current ? current.playerName : ""

    // 封面先由 curl 缓存到本地再加载：Qt 直接加载远程图片会额外占用约 20 MB 内存。
    property string artUrl: ""
    property string lastRequestedArt: ""
    property string pendingArtRemote: ""
    property string artProcPath: ""
    property int artToken: 0
    property int artProcToken: -1

    readonly property bool isPlaying: current ? current.playing : false
    readonly property bool canGoNext: current !== null
    readonly property bool canGoPrevious: current !== null
    readonly property bool canSeek: current !== null && current.lengthUs > 0
    readonly property bool canRaise: current !== null && String(current.playerName || "").length > 0
    readonly property real length: current ? current.lengthUs / 1000000 : 0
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

    readonly property string metaFormat: [
        "{{playerInstance}}",
        "{{playerName}}",
        "{{status}}",
        "{{title}}",
        "{{artist}}",
        "{{album}}",
        "{{mpris:artUrl}}",
        "{{mpris:length}}",
        "{{position}}"
    ].join("␟")

    Process {
        id: metaProc

        stdout: SplitParser {
            onRead: data => root.parseLine(data)
        }

        onExited: (exitCode, exitStatus) => root.finishPoll()
    }

    Process {
        id: actionProc

        onExited: (exitCode, exitStatus) => Qt.callLater(root.pollNow)
    }

    Process {
        id: artProc

        onExited: (exitCode, exitStatus) => root.finishArt(exitCode)
    }

    Timer {
        id: pollTimer

        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.pollNow()
    }

    function pollNow() {
        if (metaProc.running)
            return
        pendingPlayers = ({})
        metaProc.exec(["playerctl", "--all-players", "metadata", "--format", metaFormat])
    }

    function parseLine(line) {
        if (!line || line.indexOf("␟") === -1)
            return
        const f = line.split("␟")
        if (f.length < 9)
            return

        const instance = f[0].trim()
        const playerName = f[1].trim()
        if (!instance)
            return

        const status = f[2].trim()
        pendingPlayers[instance] = {
            instance: instance,
            playerName: playerName,
            status: status,
            playing: status === "Playing",
            title: f[3],
            artist: f[4],
            album: f[5],
            artUrl: f[6],
            lengthUs: Math.max(0, Number(f[7]) || 0),
            positionUs: Math.max(0, Number(f[8]) || 0)
        }
    }

    function choosePlayer() {
        const all = Object.keys(pendingPlayers).map(k => pendingPlayers[k])
        if (all.length === 0)
            return null

        // musicfox 与 playerctld 同时存在时优先真实播放器。
        const real = all.filter(p => p.instance.toLowerCase().indexOf("playerctld") === -1)
        const candidates = real.length > 0 ? real : all
        for (let i = 0; i < candidates.length; i++) {
            if (candidates[i].playing)
                return candidates[i]
        }
        return candidates[0]
    }

    function sameTrack(a, b) {
        if (!a || !b)
            return false
        return a.instance === b.instance
            && a.playerName === b.playerName
            && a.status === b.status
            && a.title === b.title
            && a.artist === b.artist
            && a.album === b.album
            && a.artUrl === b.artUrl
            && a.lengthUs === b.lengthUs
    }

    function hashString(str) {
        let h = 5381
        for (let i = 0; i < str.length; i++)
            h = ((h << 5) + h + str.charCodeAt(i)) >>> 0
        return h.toString(16)
    }

    function ensureArt(remote) {
        if (remote === lastRequestedArt)
            return
        lastRequestedArt = remote
        artToken++
        artUrl = ""
        if (remote.length === 0) {
            pendingArtRemote = ""
            return
        }
        if (artProc.running) {
            pendingArtRemote = remote
        } else {
            startArtDownload(remote)
        }
    }

    function startArtDownload(remote) {
        const path = "/tmp/quickshell-island-art-" + hashString(remote) + ".jpg"
        artProcPath = path
        artProcToken = artToken
        artProc.exec(["curl", "-fsSL", "--max-time", "12", "-o", path, remote])
    }

    function finishArt(exitCode) {
        if (pendingArtRemote.length > 0) {
            const next = pendingArtRemote
            pendingArtRemote = ""
            startArtDownload(next)
            return
        }
        if (exitCode === 0 && artProcToken === artToken && lastRequestedArt.length > 0)
            artUrl = "file://" + artProcPath
    }

    function finishPoll() {
        const chosen = choosePlayer()
        if (!chosen) {
            current = null
            position = 0
            ensureArt("")
            return
        }

        if (!sameTrack(current, chosen))
            current = chosen

        ensureArt(String(chosen.artUrl || ""))

        if (Date.now() >= seekGuardUntil)
            position = chosen.positionUs / 1000000
    }

    function runAction(args) {
        if (actionProc.running)
            return
        actionProc.exec(args)
    }

    function playerArgs(tail) {
        if (!current)
            return null
        return ["playerctl", "-p", current.instance].concat(tail)
    }

    function toggle() {
        const args = playerArgs(["play-pause"])
        if (args)
            runAction(args)
    }

    function next() {
        const args = playerArgs(["next"])
        if (args)
            runAction(args)
    }

    function previous() {
        const args = playerArgs(["previous"])
        if (args)
            runAction(args)
    }

    function seek(ratio) {
        if (!current || !canSeek)
            return
        const target = Theme.clamp(ratio, 0, 1) * length
        position = target
        seekGuardUntil = Date.now() + 900
        runAction(["playerctl", "-p", current.instance, "position", target.toFixed(3)])
    }

    function raise() {
        if (!current || !canRaise)
            return
        const busName = "org.mpris.MediaPlayer2." + current.playerName
        runAction([
            "busctl", "--user", "call", busName,
            "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2", "Raise"
        ])
    }
}
