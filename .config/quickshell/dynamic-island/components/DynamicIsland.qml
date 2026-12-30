import QtQuick
import Quickshell.Io
import "../Theme.js" as Theme

// The Dynamic Island itself.
//
// States:
//   compact (252x26)  -> mini player / date + clock (same height as waybar)
//   volume  (288x26)  -> transient HUD when volume changes from outside
//   full    (428x240) -> hover or pin: media card + volume strip
//
// Hover opens the dashboard after a short delay; clicking the background pins
// it, clicking outside the pinned island (caught by BarWindow) dismisses it.
Item {
    id: island

    property var media
    property var audio
    property string timeText: ""
    property string dateText: ""
    property bool primary: false

    // Exposed to BarWindow's click-through mask: only the pill itself catches input.
    property alias maskItem: surface

    readonly property int compactWidth: 252
    readonly property int compactHeight: 26
    readonly property int volumeWidth: 288
    readonly property int volumeHeight: 26
    readonly property int fullWidth: 428
    readonly property int fullHeight: 240

    property bool pinned: false
    property bool hoverExpanded: false
    property bool suppressHover: false
    property bool hudActive: false
    property bool armed: false

    readonly property bool fullMode: (hoverExpanded || pinned) && !suppressHover
    readonly property string mode: fullMode ? "full" : (hudActive ? "volume" : "compact")
    readonly property real targetWidth: mode === "full" ? fullWidth
                                      : (mode === "volume" ? volumeWidth : compactWidth)
    readonly property real targetHeight: mode === "full" ? fullHeight
                                       : (mode === "volume" ? volumeHeight : compactHeight)
    // 16 px matches the rounded mpris pill in waybar's style.css.
    readonly property real targetRadius: mode === "full" ? 16 : targetHeight / 2

    implicitWidth: fullWidth
    implicitHeight: fullHeight

    onFullModeChanged: {
        if (fullMode)
            hudActive = false
    }

    function open() {
        pinned = true
        suppressHover = false
    }

    // Used by the close button, IPC, and outside-click dismissal.
    function close() {
        pinned = false
        hoverExpanded = false
        hoverOpenTimer.stop()
        suppressHover = hover.hovered
    }

    // Outside click (catcher MouseArea): pointer is outside the pill.
    function dismiss() {
        pinned = false
        hoverExpanded = false
        hudActive = false
        hoverOpenTimer.stop()
        suppressHover = false
    }

    function toggle() {
        if (pinned)
            close()
        else
            open()
    }

    function togglePin() {
        if (pinned) {
            pinned = false
            // Keep it open until the pointer actually leaves.
            if (hover.hovered)
                hoverExpanded = true
        } else {
            pinned = true
        }
    }

    function showVolumeHud() {
        if (fullMode)
            return
        hudActive = true
        hudTimer.restart()
    }

    Connections {
        target: island.audio

        function onOutputChanged() {
            if (island.armed && !island.fullMode)
                island.showVolumeHud()
        }
    }

    Timer {
        id: hoverOpenTimer
        interval: 110
        repeat: false
        onTriggered: {
            if (hover.hovered && !island.suppressHover)
                island.hoverExpanded = true
        }
    }

    Timer {
        id: hudTimer
        interval: 1500
        repeat: false
        onTriggered: island.hudActive = false
    }

    // Ignore volume notifications emitted while PipeWire is still binding.
    Timer {
        id: armTimer
        interval: 1100
        running: true
        repeat: false
        onTriggered: island.armed = true
    }

    // ── Flat pill, same surface color / border language as waybar ─────────
    // No gloss, no drop shadow: waybar is flat too, and this keeps the overlay
    // light (no extra shadow effect pass).
    Rectangle {
        id: surface

        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: island.targetWidth
        height: island.targetHeight
        radius: island.targetRadius
        color: Theme.bg
        border.width: 1
        border.color: Theme.surfaceBorder
        antialiasing: true
        clip: true

        Behavior on width {
            NumberAnimation { duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.05 }
        }
        Behavior on height {
            NumberAnimation { duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.05 }
        }
        Behavior on radius {
            NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
        }

        HoverHandler {
            id: hover

            onHoveredChanged: {
                if (hovered) {
                    island.hudActive = false
                    if (!island.suppressHover)
                        hoverOpenTimer.restart()
                } else {
                    hoverOpenTimer.stop()
                    island.hoverExpanded = false
                    island.suppressHover = false
                }
            }
        }

        // Clicking any non-interactive area pins / unpins the island.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            onClicked: island.togglePin()
        }

        // ── Compact ───────────────────────────────────────────────────────
        IslandCompact {
            anchors.centerIn: parent
            width: island.compactWidth
            height: island.compactHeight
            opacity: island.mode === "compact" ? 1 : 0
            enabled: island.mode === "compact"
            active: island.mode === "compact"
            media: island.media
            dateText: island.dateText
            timeText: island.timeText

            Behavior on opacity {
                NumberAnimation { duration: island.mode === "compact" ? 230 : 80; easing.type: Easing.OutCubic }
            }
        }

        // ── Volume HUD ────────────────────────────────────────────────────
        // 音量 HUD 和展开面板按需加载/销毁：收起时只保留紧凑胶囊。
        Loader {
            anchors.centerIn: parent
            width: island.volumeWidth
            height: island.volumeHeight
            active: island.mode === "volume"
            opacity: island.mode === "volume" ? 1 : 0
            enabled: island.mode === "volume"
            sourceComponent: volumeComponent

            Behavior on opacity {
                NumberAnimation { duration: island.mode === "volume" ? 190 : 80; easing.type: Easing.OutCubic }
            }
        }

        // ── Expanded dashboard ────────────────────────────────────────────
        Loader {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: island.fullWidth
            height: island.fullHeight
            active: island.mode === "full"
            opacity: island.mode === "full" ? 1 : 0
            enabled: island.mode === "full"
            sourceComponent: expandedComponent

            Behavior on opacity {
                NumberAnimation { duration: island.mode === "full" ? 210 : 100; easing.type: Easing.OutCubic }
            }
        }
    }

    Component {
        id: volumeComponent

        IslandVolume {
            width: island.volumeWidth
            height: island.volumeHeight
            audio: island.audio
        }
    }

    Component {
        id: expandedComponent

        IslandExpanded {
            width: island.fullWidth
            height: island.fullHeight
            active: true
            media: island.media
            audio: island.audio
            timeText: island.timeText
            dateText: island.dateText
            onCloseRequested: island.close()
        }
    }

    // Runtime control for keybindings / scripts:
    //   qs -c dynamic-island ipc call dynamic-island toggle
    IpcHandler {
        enabled: island.primary
        target: "dynamic-island"

        function open(): void {
            island.open()
        }

        function close(): void {
            island.close()
        }

        function toggle(): void {
            island.toggle()
        }

        function state(): string {
            return island.mode
        }
    }
}
