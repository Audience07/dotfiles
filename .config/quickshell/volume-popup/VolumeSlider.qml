import QtQuick

// 0..100 音量滑块，支持点击、拖动和滚轮。
Item {
    id: root

    property real value: 0
    property color fillColor: "#89b4fa"
    property color trackColor: "#313244"
    property color knobColor: "#cdd6f4"

    property bool dragging: false
    property real dragValue: 0
    property real pendingValue: -1

    readonly property real shownValue: dragging
                                       ? dragValue
                                       : (pendingValue >= 0 ? pendingValue
                                                            : Math.max(0, Math.min(100, value)))

    signal setRequested(real percent)

    implicitHeight: 20

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: root.trackColor

        Rectangle {
            width: Math.max(height, track.width * Math.max(0, Math.min(100, root.shownValue)) / 100)
            height: parent.height
            radius: parent.radius
            color: root.fillColor
        }
    }

    Rectangle {
        id: knob
        width: 12
        height: 12
        radius: width / 2
        color: root.knobColor
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(track.width - width,
            track.width * Math.max(0, Math.min(100, root.shownValue)) / 100 - width / 2))
        scale: root.dragging || hover.hovered ? 1.12 : 1

        Behavior on scale {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    Timer {
        id: pendingTimer
        interval: 450
        onTriggered: root.pendingValue = -1
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        preventStealing: true

        function percentAt(x) {
            return Math.max(0, Math.min(100, x / width * 100))
        }

        onPressed: function(mouse) {
            pendingTimer.stop()
            root.pendingValue = -1
            root.dragging = true
            root.dragValue = percentAt(mouse.x)
            root.setRequested(Math.round(root.dragValue))
        }

        onPositionChanged: function(mouse) {
            if (!root.dragging)
                return
            root.dragValue = percentAt(mouse.x)
            root.setRequested(Math.round(root.dragValue))
        }

        onReleased: function(mouse) {
            if (!root.dragging)
                return
            root.dragValue = percentAt(mouse.x)
            root.setRequested(Math.round(root.dragValue))
            root.dragging = false
            root.pendingValue = root.dragValue
            pendingTimer.restart()
        }

        onCanceled: {
            root.dragging = false
            root.pendingValue = -1
        }

        onWheel: function(wheel) {
            if (root.dragging || wheel.angleDelta.y === 0)
                return
            pendingTimer.stop()
            root.pendingValue = -1
            var step = wheel.angleDelta.y > 0 ? 5 : -5
            root.setRequested(Math.max(0, Math.min(100, Math.round(root.shownValue) + step)))
            wheel.accepted = true
        }
    }
}
