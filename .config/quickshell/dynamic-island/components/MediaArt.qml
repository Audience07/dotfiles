import QtQuick
import Quickshell.Widgets
import "../Theme.js" as Theme

// Album cover with a rounded mask, network image loading and a gradient
// placeholder while art is missing / loading.
Item {
    id: root

    property string source: ""
    property real radius: 10
    property bool border: true

    implicitWidth: 32
    implicitHeight: 32

    ClippingRectangle {
        anchors.fill: parent
        radius: root.radius
        color: "#313244"
        border.width: 1
        border.color: root.border ? "#33cdd6f4" : "transparent"

        // Placeholder: Catppuccin surface gradient with a blue music note.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#313244" }
                GradientStop { position: 0.55; color: "#45475a" }
                GradientStop { position: 1.0; color: "#585b70" }
            }
        }

        Rectangle {
            width: root.width * 0.95
            height: width
            radius: width / 2
            x: root.width * 0.48
            y: -root.height * 0.30
            color: "#1F89b4fa"
        }

        Rectangle {
            width: root.width * 0.65
            height: width
            radius: width / 2
            x: -root.width * 0.28
            y: root.height * 0.58
            color: "#14cba6f7"
        }

        Text {
            anchors.centerIn: parent
            text: Theme.icons.musicNote
            color: "#89b4fa"
            font.family: Theme.iconFont
            font.pixelSize: Math.max(11, Math.round(Math.min(root.width, root.height) * 0.34))
        }

        Image {
            anchors.fill: parent
            source: root.source
            asynchronous: true
            cache: false
            smooth: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: Math.max(64, Math.ceil(root.width * 2))
            sourceSize.height: Math.max(64, Math.ceil(root.height * 2))
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
            }
        }
    }
}
