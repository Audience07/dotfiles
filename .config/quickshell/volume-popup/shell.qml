import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland

ShellRoot {
    id: shellRoot

    PanelWindow {
        id: win

        // ---------- 状态 ----------
        readonly property var defaultSink: Pipewire.defaultAudioSink
        readonly property var sinkAudio: defaultSink ? defaultSink.audio : null
        readonly property bool audioReady: Pipewire.ready && sinkAudio !== null
        readonly property int volume: sinkAudio ? Math.round(clamp(sinkAudio.volume, 0, 1) * 100) : 0
        readonly property bool muted: sinkAudio ? sinkAudio.muted : false
        readonly property string sinkName: defaultSink
            ? (defaultSink.nickname || defaultSink.description || defaultSink.name || "音频输出")
            : "音频输出"
        readonly property string volumeIcon: !audioReady || muted || volume <= 0
            ? "󰖁"
            : (volume < 34 ? "󰕿" : (volume < 67 ? "󰖀" : "󰕾"))

        readonly property var sinks: {
            const arr = [];
            const def = Pipewire.defaultAudioSink;
            const raw = Pipewire.nodes.values;
            for (let i = 0; i < raw.length; i++) {
                const n = raw[i];
                if (!n) continue;
                const p = n.properties || {};
                if (String(p["media.class"] || "") !== "Audio/Sink") continue;
                arr.push({
                    node: n,
                    name: n.nickname || n.description || n.name || "未知设备",
                    description: n.description || "",
                    active: def !== null && n.name === def.name,
                    icon: sinkIcon(n),
                });
            }
            arr.sort((a, b) => {
                if (a.active !== b.active) return a.active ? -1 : 1;
                return a.name.localeCompare(b.name);
            });
            return arr;
        }

        readonly property var streams: {
            const arr = [];
            const raw = Pipewire.nodes.values;
            for (let i = 0; i < raw.length; i++) {
                const n = raw[i];
                if (!n) continue;
                const p = n.properties || {};
                if (String(p["media.class"] || "") !== "Stream/Output/Audio") continue;
                const name = String(p["application.name"] || p["media.name"] || n.name || "未知应用");
                arr.push({ node: n, name: name });
            }
            arr.sort((a, b) => a.name.localeCompare(b.name));
            return arr;
        }

        // ---------- 窗口 ----------
        screen: Quickshell.screens[0]
        color: "transparent"
        anchors {
            top: true
            left: true
            right: true
        }
        implicitHeight: screen ? screen.height : 800
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-volume-popup"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        mask: Region {
            Region { item: catcher }
            Region { item: popup }
        }

        // 绑定所有 PipeWire 节点的 audio 属性，默认输出和应用流才能被读写。
        PwObjectTracker {
            objects: Pipewire.nodes.values
        }

        // ---------- 工具函数 ----------
        function clamp(value, low, high) {
            return Math.max(low, Math.min(high, value));
        }

        function sinkIcon(node) {
            const text = String((node.nickname || "") + " " + (node.description || "") + " " + (node.name || "")).toLowerCase();
            if (text.indexOf("bluez") >= 0 || text.indexOf("bluetooth") >= 0) return "󰂯";
            if (text.indexOf("head") >= 0 || text.indexOf("耳") >= 0) return "󰋋";
            return "󰕾";
        }

        function sinkVolume(node) {
            if (!node || !node.ready || !node.audio) return 0;
            return Math.round(clamp(node.audio.volume, 0, 1) * 100);
        }

        function sinkMuted(node) {
            return node && node.ready && node.audio ? node.audio.muted : false;
        }

        function streamIcon(audio) {
            if (!audio || audio.muted) return "󰖁";
            const v = clamp(audio.volume, 0, 1) * 100;
            return v < 34 ? "󰕿" : (v < 67 ? "󰖀" : "󰕾");
        }

        function setVolume(percent) {
            if (!sinkAudio) return;
            const value = clamp(percent, 0, 100);
            sinkAudio.volume = value / 100;
            if (sinkAudio.muted && value > 0)
                sinkAudio.muted = false;
        }

        function toggleMute() {
            if (sinkAudio)
                sinkAudio.muted = !sinkAudio.muted;
        }

        function setDefaultSink(node) {
            if (!node || sinkProc.running) return;
            sinkProc.exec(["wpctl", "set-default", String(node.id)]);
        }

        function setStreamVolume(node, percent) {
            if (!node || !node.ready || !node.audio) return;
            const value = clamp(percent, 0, 100);
            node.audio.volume = value / 100;
            if (node.audio.muted && value > 0)
                node.audio.muted = false;
        }

        function toggleStreamMute(node) {
            if (node && node.ready && node.audio)
                node.audio.muted = !node.audio.muted;
        }

        function openMixer() {
            mixerProc.startDetached();
            Qt.quit();
        }

        function closePopup() {
            Qt.quit();
        }

        Process {
            id: sinkProc
        }

        Process {
            id: mixerProc
            command: ["pavucontrol"]
        }

        // ---------- 点击外部关闭 ----------
        Item {
            id: catcher
            anchors.fill: parent

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: win.closePopup()
            }
        }

        // ---------- 弹窗 ----------
        Rectangle {
            id: popup

            anchors {
                top: parent.top
                right: parent.right
                topMargin: 32
                rightMargin: 8
            }
            width: 360
            height: 460
            radius: 14
            color: "#1e1e2e"
            border.width: 1
            border.color: "#45475a"
            focus: true

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: mouse => mouse.accepted = true
            }

            Keys.onEscapePressed: event => {
                win.closePopup();
                event.accepted = true;
            }

            Component.onCompleted: popup.forceActiveFocus()

            component IconBtn: Rectangle {
                id: btn
                property string glyph: ""
                property bool highlighted: false
                signal clicked()

                width: 28
                height: 28
                radius: 8
                color: ma.containsMouse ? "#313244" : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: btn.glyph
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: btn.highlighted ? "#89b4fa" : (ma.containsMouse ? "#cdd6f4" : "#a6adc8")
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    enabled: btn.enabled
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: btn.clicked()
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // ---------- 顶栏 ----------
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: win.volumeIcon
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        color: win.muted ? "#6c7086" : "#89b4fa"
                    }

                    Text {
                        text: "音量"
                        color: "#cdd6f4"
                        font.family: "Noto Sans CJK SC"
                        font.pixelSize: 15
                        font.bold: true
                    }

                    Item { Layout.fillWidth: true }

                    // 打开完整混音器
                    IconBtn {
                        glyph: "󰒓"
                        onClicked: win.openMixer()
                    }

                    IconBtn {
                        glyph: "󰅖"
                        onClicked: win.closePopup()
                    }
                }

                // ---------- 内容 ----------
                Flickable {
                    id: flick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: contentColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: contentHeight > height

                    Column {
                        id: contentColumn
                        width: flick.width
                        spacing: 10

                        // ---------- 输出主控 ----------
                        Rectangle {
                            width: parent.width
                            height: 96
                            radius: 10
                            color: "#181825"
                            border.width: 1
                            border.color: "#313244"

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Rectangle {
                                        width: 30
                                        height: 30
                                        radius: 8
                                        color: muteMa.containsMouse ? "#45475a" : "#313244"

                                        Text {
                                            anchors.centerIn: parent
                                            text: win.volumeIcon
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 16
                                            color: win.muted ? "#6c7086" : "#89b4fa"
                                        }

                                        MouseArea {
                                            id: muteMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.toggleMute()
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: win.sinkName
                                            color: "#cdd6f4"
                                            font.family: "Noto Sans CJK SC"
                                            font.pixelSize: 13
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            text: !win.audioReady ? "未检测到音频输出" : (win.muted ? "已静音" : "输出设备")
                                            color: win.muted ? "#f9e2af" : "#6c7086"
                                            font.family: "Noto Sans CJK SC"
                                            font.pixelSize: 10
                                        }
                                    }

                                    Text {
                                        Layout.preferredWidth: 48
                                        horizontalAlignment: Text.AlignRight
                                        text: win.muted ? "静音" : win.volume + "%"
                                        color: win.muted ? "#a6adc8" : "#cdd6f4"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 13
                                        font.bold: true
                                    }
                                }

                                VolumeSlider {
                                    Layout.fillWidth: true
                                    height: 22
                                    value: win.volume
                                    fillColor: win.muted ? "#7f849c" : "#89b4fa"
                                    onSetRequested: function(percent) { win.setVolume(percent) }
                                }
                            }
                        }

                        // ---------- 输出设备 ----------
                        Text {
                            text: "输出设备"
                            color: "#a6adc8"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 11
                            font.bold: true
                        }

                        Column {
                            id: sinkList
                            width: parent.width
                            spacing: 4

                            Repeater {
                                model: win.sinks

                                delegate: Rectangle {
                                    id: sinkRow
                                    required property var modelData

                                    width: sinkList.width
                                    height: 40
                                    radius: 8
                                    color: modelData.active
                                        ? "#283447"
                                        : (sinkMa.containsMouse ? "#313244" : "transparent")
                                    border.width: modelData.active ? 1 : 0
                                    border.color: "#89b4fa"

                                    MouseArea {
                                        id: sinkMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: modelData.active ? Qt.ArrowCursor : Qt.PointingHandCursor
                                        onClicked: {
                                            if (!modelData.active) win.setDefaultSink(modelData.node);
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 10
                                        spacing: 10

                                        Text {
                                            text: sinkRow.modelData.icon
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 15
                                            color: sinkRow.modelData.active ? "#89b4fa" : "#a6adc8"
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: sinkRow.modelData.name
                                            color: "#cdd6f4"
                                            font.family: "Noto Sans CJK SC"
                                            font.pixelSize: 12
                                            font.bold: sinkRow.modelData.active
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            visible: sinkRow.modelData.active
                                            text: "默认"
                                            color: "#89b4fa"
                                            font.family: "Noto Sans CJK SC"
                                            font.pixelSize: 11
                                        }
                                    }
                                }
                            }
                        }

                        // ---------- 应用音量 ----------
                        Text {
                            text: "应用音量"
                            color: "#a6adc8"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 11
                            font.bold: true
                        }

                        Text {
                            visible: win.streams.length === 0
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "暂无正在播放的应用"
                            color: "#585b70"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 12
                            topPadding: 8
                            bottomPadding: 8
                        }

                        Column {
                            id: streamList
                            width: parent.width
                            spacing: 4

                            Repeater {
                                model: win.streams

                                delegate: Rectangle {
                                    id: streamRow
                                    required property var modelData
                                    readonly property var node: modelData.node
                                    readonly property var audio: node && node.ready ? node.audio : null
                                    readonly property int vol: audio ? Math.round(win.clamp(audio.volume, 0, 1) * 100) : 0
                                    readonly property bool isMuted: audio ? audio.muted : false

                                    width: streamList.width
                                    height: 62
                                    radius: 8
                                    color: "#181825"
                                    border.width: 1
                                    border.color: "#313244"

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        anchors.topMargin: 8
                                        anchors.bottomMargin: 8
                                        spacing: 4

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Text {
                                                Layout.fillWidth: true
                                                text: streamRow.modelData.name
                                                color: "#cdd6f4"
                                                font.family: "Noto Sans CJK SC"
                                                font.pixelSize: 12
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                text: streamRow.isMuted ? "静音" : streamRow.vol + "%"
                                                color: streamRow.isMuted ? "#a6adc8" : "#6c7086"
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 10
                                            }

                                            Rectangle {
                                                width: 26
                                                height: 22
                                                radius: 6
                                                color: streamMuteMa.containsMouse ? "#45475a" : "#313244"

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: win.streamIcon(streamRow.audio)
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 12
                                                    color: streamRow.isMuted ? "#6c7086" : "#cdd6f4"
                                                }

                                                MouseArea {
                                                    id: streamMuteMa
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.toggleStreamMute(streamRow.node)
                                                }
                                            }
                                        }

                                        VolumeSlider {
                                            Layout.fillWidth: true
                                            height: 18
                                            value: streamRow.vol
                                            fillColor: streamRow.isMuted ? "#7f849c" : "#89b4fa"
                                            onSetRequested: function(percent) {
                                                win.setStreamVolume(streamRow.node, percent);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- 底部提示 ----------
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "拖动或滚轮调节音量 · Esc 关闭"
                    color: "#585b70"
                    font.family: "Noto Sans CJK SC"
                    font.pixelSize: 10
                }
            }
        }
    }
}
