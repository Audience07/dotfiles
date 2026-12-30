import QtQuick
import "../Theme.js" as Theme

// Thin media progress bar. Drag to preview, release to seek.
Item {
    id: root

    property real value: 0
    property bool interactive: true

    property bool dragging: false
    property real dragValue: 0
    property real pendingValue: -1

    readonly property real shownValue: dragging
                                       ? dragValue
                                       : (pendingValue >= 0 ? pendingValue : Theme.clamp(value, 0, 1))

    signal seekRequested(real ratio)

    implicitWidth: 220
    implicitHeight: 12

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: hover.hovered || root.dragging ? 5 : 4
        radius: height / 2
        color: Theme.track

        Behavior on height {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }

        Rectangle {
            width: Math.max(height, track.width * Theme.clamp(root.shownValue, 0, 1))
            height: parent.height
            radius: parent.radius
            color: Theme.blue
        }
    }

    Rectangle {
        id: knob
        width: 10
        height: 10
        radius: width / 2
        color: Theme.knob
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.clamp(track.width * Theme.clamp(root.shownValue, 0, 1) - width / 2, 0, track.width - width)
        opacity: root.dragging ? 1 : (hover.hovered && root.interactive ? 1 : 0)
        scale: root.dragging ? 1.25 : 1

        Behavior on opacity { NumberAnimation { duration: 120 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }

    HoverHandler {
        id: hover
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    Timer {
        id: pendingTimer
        interval: 900
        onTriggered: root.pendingValue = -1
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        enabled: root.interactive
        preventStealing: true

        function ratioAt(x) {
            return Theme.clamp(x / width, 0, 1)
        }

        onPressed: function(mouse) {
            pendingTimer.stop()
            root.pendingValue = -1
            root.dragging = true
            root.dragValue = ratioAt(mouse.x)
        }

        onPositionChanged: function(mouse) {
            if (root.dragging)
                root.dragValue = ratioAt(mouse.x)
        }

        onReleased: function(mouse) {
            if (!root.dragging)
                return
            root.dragValue = ratioAt(mouse.x)
            var target = root.dragValue
            root.dragging = false
            root.pendingValue = target
            pendingTimer.restart()
            root.seekRequested(target)
        }

        onCanceled: {
            root.dragging = false
            root.pendingValue = -1
        }
    }
}
