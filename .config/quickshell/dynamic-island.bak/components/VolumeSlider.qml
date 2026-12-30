import QtQuick
import "../Theme.js" as Theme

// 0..100 volume slider with drag, click and mouse-wheel support.
Item {
    id: root

    property real value: 0
    property color fillColor: Theme.blue
    property color trackColor: Theme.track

    property bool dragging: false
    property real dragValue: 0
    property real pendingValue: -1

    readonly property real shownValue: dragging
                                       ? dragValue
                                       : (pendingValue >= 0 ? pendingValue : Theme.clamp(value, 0, 100))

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
            width: Math.max(height, track.width * Theme.clamp(root.shownValue, 0, 100) / 100)
            height: parent.height
            radius: parent.radius
            color: root.fillColor

            Behavior on color {
                ColorAnimation { duration: 150 }
            }
        }
    }

    Rectangle {
        id: knob
        width: 12
        height: 12
        radius: width / 2
        color: Theme.knob
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.clamp(track.width * Theme.clamp(root.shownValue, 0, 100) / 100 - width / 2, 0, track.width - width)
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
        interval: 700
        onTriggered: root.pendingValue = -1
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        preventStealing: true

        function percentAt(x) {
            return Theme.clamp(x / width * 100, 0, 100)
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
            root.setRequested(Theme.clamp(Math.round(root.shownValue) + step, 0, 100))
            wheel.accepted = true
        }
    }
}
