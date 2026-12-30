import QtQuick
import "../Theme.js" as Theme

// Expanded 428x240 dashboard:
//   header -> media card (or a large clock when nothing is playing) -> volume
// System stats stay in waybar; the island only handles live activities.
Item {
    id: root

    property var media
    property var audio
    property bool active: true
    property string timeText: ""
    property string dateText: ""

    signal closeRequested()

    readonly property bool hasMedia: media ? media.hasMedia : false
    readonly property bool playing: active && hasMedia && media.isPlaying
    readonly property string cleanTitle: hasMedia
                                        ? String(media.title || "").replace(/\s+/g, " ").trim()
                                        : ""
    readonly property string cleanArtist: hasMedia
                                         ? String(media.artist || "").replace(/\s+/g, " ").trim()
                                         : ""
    readonly property string cleanAlbum: {
        if (!hasMedia)
            return ""
        var album = String(media.album || "").replace(/\s+/g, " ").trim()
        if (album.toLowerCase() === cleanTitle.toLowerCase())
            return ""
        return album
    }

    implicitWidth: 428
    implicitHeight: 240

    // ── Header ────────────────────────────────────────────────────────────
    Equalizer {
        x: 21
        y: 20
        width: 18
        height: 12
        maxBarHeight: 12
        playing: root.playing
        color: root.hasMedia ? (root.playing ? Theme.green : Theme.textFaint) : Theme.blue
    }

    Text {
        x: 46
        y: 17
        height: 18
        verticalAlignment: Text.AlignVCenter
        text: root.hasMedia ? (root.playing ? "正在播放" : "已暂停") : "今日"
        color: Theme.textDim
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    // Close button
    Item {
        id: closeButton
        x: 382
        y: 15
        width: 26
        height: 26

        Rectangle {
            anchors.fill: parent
            radius: 13
            color: closeHover.hovered ? Theme.chipHover : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Text {
            anchors.centerIn: parent
            text: Theme.icons.close
            color: closeHover.hovered ? Theme.text : Theme.textDim
            font.family: Theme.iconFont
            font.pixelSize: 11
        }

        HoverHandler {
            id: closeHover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    // ── Media card ────────────────────────────────────────────────────────
    Item {
        visible: root.hasMedia
        anchors.fill: parent

        MediaArt {
            id: albumArt
            x: 20
            y: 48
            width: 128
            height: 128
            radius: 26
            source: root.hasMedia ? root.media.artUrl : ""

            MouseArea {
                anchors.fill: parent
                enabled: root.media ? root.media.canRaise : false
                cursorShape: Qt.PointingHandCursor
                onClicked: root.media.raise()
            }
        }

        Item {
            x: 162
            y: 48
            width: 246
            height: 132

            Text {
                x: 0
                y: 0
                width: parent.width
                text: root.cleanTitle
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 18
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                x: 0
                y: 29
                width: parent.width
                text: root.cleanArtist.length > 0 ? root.cleanArtist : "未知艺术家"
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                x: 0
                y: 48
                width: parent.width
                visible: root.cleanAlbum.length > 0
                text: root.cleanAlbum
                color: Theme.textFaint
                font.family: Theme.font
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            SeekBar {
                x: 0
                y: 69
                width: parent.width
                height: 12
                value: root.media ? root.media.progress : 0
                interactive: root.media ? root.media.canSeek : false
                onSeekRequested: function(ratio) {
                    if (root.media)
                        root.media.seek(ratio)
                }
            }

            Text {
                x: 0
                y: 82
                text: root.media ? Theme.formatTime(root.media.position) : "00:00"
                color: Theme.textFaint
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
            }

            Text {
                anchors.right: parent.right
                y: 82
                text: "-" + (root.media ? Theme.formatTime(Math.max(0, root.media.length - root.media.position)) : "00:00")
                color: Theme.textFaint
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
            }

            // Previous
            Item {
                id: previousButton
                x: 58
                y: 99
                width: 30
                height: 30
                opacity: root.media && root.media.canGoPrevious ? 1 : 0.35

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: prevHover.hovered && root.media && root.media.canGoPrevious ? Theme.chipHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }
                }

                Text {
                    anchors.centerIn: parent
                    text: Theme.icons.previous
                    color: Theme.text
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                }

                HoverHandler {
                    id: prevHover
                    enabled: root.media && root.media.canGoPrevious
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.media && root.media.canGoPrevious
                    onClicked: root.media.previous()
                }
            }

            // Play / pause
            Item {
                id: playButton
                x: 108
                y: 97
                width: 34
                height: 34

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: playHover.hovered ? Theme.blueSoft : Theme.blue
                    scale: playHover.hovered ? 1.05 : 1

                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                }

                Text {
                    anchors.centerIn: parent
                    text: root.playing ? Theme.icons.pause : Theme.icons.play
                    color: "#1e1e2e"
                    font.family: Theme.iconFont
                    font.pixelSize: 17
                }

                HoverHandler {
                    id: playHover
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: if (root.media) root.media.toggle()
                }
            }

            // Next
            Item {
                id: nextButton
                x: 162
                y: 99
                width: 30
                height: 30
                opacity: root.media && root.media.canGoNext ? 1 : 0.35

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: nextHover.hovered && root.media && root.media.canGoNext ? Theme.chipHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }
                }

                Text {
                    anchors.centerIn: parent
                    text: Theme.icons.next
                    color: Theme.text
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                }

                HoverHandler {
                    id: nextHover
                    enabled: root.media && root.media.canGoNext
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.media && root.media.canGoNext
                    onClicked: root.media.next()
                }
            }
        }
    }

    // ── Big clock fallback when no player is active ───────────────────────
    Item {
        visible: !root.hasMedia
        anchors.fill: parent

        Text {
            x: 20
            y: 44
            text: root.timeText
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 64
            font.weight: Font.Bold
            font.letterSpacing: -1
        }

        Text {
            x: 23
            y: 132
            text: root.dateText
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Medium
        }

        Rectangle {
            x: 252
            y: 56
            width: 156
            height: 112
            radius: 26
            color: Theme.cardBg
            border.width: 1
            border.color: Theme.cardBorder

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 16
                width: 44
                height: 44
                radius: 22
                color: "#1F89b4fa"

                Text {
                    anchors.centerIn: parent
                    text: Theme.icons.music
                    color: Theme.blue
                    font.family: Theme.iconFont
                    font.pixelSize: 20
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 68
                text: "暂无播放"
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 88
                text: "播放音乐后显示动态"
                color: Theme.textFaint
                font.family: Theme.font
                font.pixelSize: 11
            }
        }
    }

    // ── Volume strip ──────────────────────────────────────────────────────
    Rectangle {
        id: volumeStrip
        x: 20
        y: 190
        width: 388
        height: 32
        radius: 16
        color: Theme.cardBg
        border.width: 1
        border.color: Theme.cardBorder

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse
            onWheel: function(event) {
                if (!root.audio || event.angleDelta.y === 0)
                    return
                root.audio.adjust(event.angleDelta.y > 0 ? 5 : -5)
                event.accepted = true
            }
        }

        Item {
            id: muteButton
            x: 3
            y: 2
            width: 28
            height: 28

            Rectangle {
                anchors.fill: parent
                radius: 14
                color: muteHover.hovered ? Theme.chipHover : "transparent"
                Behavior on color { ColorAnimation { duration: 110 } }
            }

            Text {
                anchors.centerIn: parent
                text: root.audio ? root.audio.icon : Theme.icons.volumeMute
                color: root.audio && root.audio.muted ? Theme.textDim : Theme.text
                font.family: Theme.iconFont
                font.pixelSize: 14
            }

            HoverHandler {
                id: muteHover
                cursorShape: Qt.PointingHandCursor
            }

            MouseArea {
                anchors.fill: parent
                onClicked: if (root.audio) root.audio.toggleMute()
            }
        }

        VolumeSlider {
            x: 38
            y: 6
            width: 288
            height: 20
            value: root.audio ? root.audio.volume : 0
            fillColor: root.audio && root.audio.muted ? Theme.textFaint : Theme.blue
            onSetRequested: function(percent) {
                if (root.audio)
                    root.audio.setVolume(percent)
            }
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            horizontalAlignment: Text.AlignRight
            text: root.audio && root.audio.muted ? "静音" : (root.audio ? root.audio.volume : 0) + "%"
            color: root.audio && root.audio.muted ? Theme.textDim : Theme.text
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }
}
