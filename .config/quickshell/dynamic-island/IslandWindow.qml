import QtQuick
import Quickshell
import Quickshell.Wayland
import "components"
import "services"
import "Theme.js" as Theme

// Minimal always-on-top overlay that sits at the top center of each screen,
// on top of the existing waybar. It reserves no space (waybar still owns the
// exclusive zone) and passes all input through except on the island itself.
PanelWindow {
    id: win

    required property var modelData

    readonly property bool primaryScreen: modelData.name === Quickshell.screens[0].name

    readonly property string timeText: Theme.pad2(clock.hours) + ":" + Theme.pad2(clock.minutes)
    readonly property string dateLong: {
        var date = clock.date
        var weekdays = ["日", "一", "二", "三", "四", "五", "六"]
        return (date.getMonth() + 1) + "月" + date.getDate() + "日 星期" + weekdays[date.getDay()]
    }

    screen: modelData
    color: "transparent"
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: modelData.height
    exclusionMode: ExclusionMode.Ignore

    // Overlay keeps the island above waybar (which lives on the Top layer).
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-dynamic-island"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        // While pinned, the whole screen catches one click to dismiss.
        Region { item: island.pinned ? catcher : null }
        Region { item: island.maskItem }
    }

    SystemClock {
        id: clock
        enabled: true
        precision: SystemClock.Minutes
    }

    MediaService { id: media }
    AudioService { id: audio }

    // Full-screen dismiss layer, only hit-testable while the island is pinned.
    Item {
        id: catcher
        anchors.fill: parent

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: island.dismiss()
        }
    }

    // Compact / HUD states are 26 px tall, exactly matching waybar's height,
    // and start at y = 0. The expanded panel keeps the same top edge and drops
    // down over the windows.
    DynamicIsland {
        id: island
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 0
        width: 428
        height: 240
        primary: win.primaryScreen
        media: media
        audio: audio
        timeText: win.timeText
        dateText: win.dateLong
    }
}
