import QtQuick
import "../Theme.js" as Theme

// Transient 288x26 volume HUD (same height as waybar), shown when volume
// changes from outside while the island is neither hovered nor pinned.
Item {
    id: root

    property var audio

    readonly property int volume: audio ? audio.volume : 0
    readonly property bool muted: audio ? (audio.muted || audio.volume <= 0) : true

    implicitWidth: 288
    implicitHeight: 26

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        horizontalAlignment: Text.AlignHCenter
        text: root.audio ? root.audio.icon : Theme.icons.volumeMute
        color: root.muted ? Theme.textDim : Theme.text
        font.family: Theme.iconFont
        font.pixelSize: 14
    }

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.leftMargin: 44
        anchors.verticalCenter: parent.verticalCenter
        width: 184
        height: 5
        radius: 2.5
        color: Theme.track

        Rectangle {
            width: track.width * Theme.clamp(root.volume, 0, 100) / 100
            height: parent.height
            radius: parent.radius
            color: root.muted ? Theme.textFaint : Theme.blue

            Behavior on width {
                NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
            }

            Behavior on color {
                ColorAnimation { duration: 150 }
            }
        }
    }

    Text {
        anchors.left: track.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        text: root.muted ? "静音" : root.volume + "%"
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }
}
