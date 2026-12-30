import QtQuick
import "../Theme.js" as Theme

// Four tiny animated bars used as the "live activity" indicator.
Item {
    id: root

    property bool playing: false
    // 只有当前实际可见的均衡器才允许运行定时器；隐藏的展开页不空转。
    property bool active: true
    property color color: Theme.green
    property real maxBarHeight: 14
    property int barCount: 4
    property real phase: 0

    readonly property var idleLevels: [0.38, 0.72, 0.52, 0.88]
    readonly property var order: [0.0, 1.7, 0.9, 2.5]

    implicitWidth: barCount * 3 + (barCount - 1) * 2
    implicitHeight: maxBarHeight

    function levelFor(index) {
        if (!playing)
            return idleLevels[index % idleLevels.length]

        var offset = order[index % order.length]
        var waveA = Math.sin(phase + offset * 1.7) * 0.5 + 0.5
        var waveB = Math.sin(phase * 0.62 + offset * 0.8) * 0.5 + 0.5
        return 0.28 + 0.72 * (0.65 * waveA + 0.35 * waveB)
    }

    Timer {
        // 逐步更新而非持续 60fps 动画：全屏透明图层上每次重绘都有成本。
        interval: 180
        repeat: true
        running: root.playing && root.active
        onTriggered: root.phase += 0.5
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 2

        Repeater {
            model: root.barCount

            delegate: Item {
                required property int index
                width: 3
                height: root.maxBarHeight

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(3, root.levelFor(index) * root.maxBarHeight)
                    radius: 1.5
                    color: root.color
                }
            }
        }
    }
}
