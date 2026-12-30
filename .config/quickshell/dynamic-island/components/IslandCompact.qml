import QtQuick
import "../Theme.js" as Theme

// Collapsed 252x26 pill (same height as waybar):
// mini album art + current track + equalizer, or date + clock when idle.
Item {
    id: root

    property var media
    property bool active: true
    property string dateText: ""
    property string timeText: ""

    readonly property bool hasMedia: media ? media.hasMedia : false
    readonly property string cleanTitle: hasMedia
                                        ? String(media.title || "").replace(/\s+/g, " ").trim()
                                        : ""

    implicitWidth: 252
    implicitHeight: 26

    MediaArt {
        visible: root.hasMedia
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        height: 22
        radius: 7
        source: root.hasMedia ? root.media.artUrl : ""
    }

    Text {
        visible: root.hasMedia
        anchors.left: parent.left
        anchors.leftMargin: 32
        anchors.right: equalizer.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: root.cleanTitle
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    Equalizer {
        id: equalizer
        visible: root.hasMedia
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 12
        maxBarHeight: 12
        playing: root.hasMedia && root.media.isPlaying
        active: root.active
        color: playing ? Theme.green : Theme.textFaint
    }

    // No player: a small calendar tile replaces the album art.
    Rectangle {
        visible: !root.hasMedia
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        height: 22
        radius: 7
        color: Theme.cardBg
        border.width: 1
        border.color: Theme.cardBorder

        Text {
            anchors.centerIn: parent
            text: Theme.icons.calendar
            color: Theme.blue
            font.family: Theme.iconFont
            font.pixelSize: 11
        }
    }

    Text {
        visible: !root.hasMedia
        anchors.left: parent.left
        anchors.leftMargin: 32
        anchors.right: fallbackTime.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: root.dateText
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    Text {
        id: fallbackTime
        visible: !root.hasMedia
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.timeText
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }
}
