import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import Quickshell.Wayland

ShellRoot {
    id: shellRoot

    PanelWindow {
        id: win

        // ---------- 状态 ----------
        readonly property var wifiDevice: {
            const list = Networking.devices.values;
            for (let i = 0; i < list.length; i++) {
                if (list[i].type === DeviceType.Wifi) return list[i];
            }
            return null;
        }
        readonly property bool wifiOn: Networking.wifiEnabled
        readonly property bool hasHardware: Networking.wifiHardwareEnabled

        property string errorText: ""
        property string promptError: ""
        property var promptNet: null
        property var pendingNet: null
        property var promptedNet: null
        property bool pskTried: false
        property bool scanStarted: false

        readonly property var networks: {
            if (!wifiDevice || !wifiDevice.networks) return [];
            const raw = wifiDevice.networks.values;
            const map = {};
            for (let i = 0; i < raw.length; i++) {
                const n = raw[i];
                if (!n || !n.name) continue;
                const prev = map[n.name];
                if (!prev || n.connected || (!prev.connected && n.signalStrength > prev.signalStrength)) {
                    map[n.name] = n;
                }
            }
            const arr = Object.keys(map).map(k => {
                const n = map[k];
                return {
                    net: n,
                    name: n.name,
                    signal: n.signalStrength,
                    connected: n.connected,
                    known: n.known,
                    secured: isSecured(n.security),
                    psk: isPsk(n.security),
                    connecting: pendingNet === n && !n.connected,
                };
            });
            arr.sort((a, b) => {
                if (a.connected !== b.connected) return a.connected ? -1 : 1;
                if (a.signal !== b.signal) return b.signal - a.signal;
                return a.name.localeCompare(b.name);
            });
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
        WlrLayershell.namespace: "quickshell-wifi-popup"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        mask: Region {
            Region { item: catcher }
            Region { item: popup }
        }

        // ---------- 工具函数 ----------
        function isSecured(sec) {
            return sec !== WifiSecurityType.Open
                && sec !== WifiSecurityType.Owe
                && sec !== WifiSecurityType.Unknown;
        }

        function isPsk(sec) {
            return sec === WifiSecurityType.WpaPsk
                || sec === WifiSecurityType.Wpa2Psk
                || sec === WifiSecurityType.Sae;
        }

        function securityName(sec) {
            if (isPsk(sec)) return "WPA/WPA2";
            if (sec === WifiSecurityType.Open || sec === WifiSecurityType.Owe) return "开放";
            return WifiSecurityType.toString(sec);
        }

        function signalIcon(strength) {
            if (strength >= 0.8) return "󰤨";
            if (strength >= 0.6) return "󰤥";
            if (strength >= 0.4) return "󰤢";
            if (strength >= 0.2) return "󰤟";
            return "󰤯";
        }

        function reasonText(reason) {
            switch (reason) {
            case ConnectionFailReason.WifiAuthTimeout:
                return "认证超时，请检查密码";
            case ConnectionFailReason.WifiClientFailed:
                return "连接失败";
            case ConnectionFailReason.WifiNetworkLost:
                return "网络已断开";
            case ConnectionFailReason.WifiClientDisconnected:
                return "连接已断开";
            case ConnectionFailReason.NoSecrets:
                return "需要密码";
            default:
                return "连接失败";
            }
        }

        // ---------- 操作 ----------
        function startConnect(net) {
            win.errorText = "";
            win.promptError = "";
            win.pendingNet = net;
            net.connect();
        }

        function openPrompt(net, message) {
            win.errorText = "";
            win.promptError = message || "";
            win.promptNet = net;
        }

        function closePrompt() {
            win.promptNet = null;
            win.promptError = "";
            win.promptedNet = null;
            win.pskTried = false;
        }

        function handleClick(net) {
            if (!net || net.connected || !win.wifiOn) return;
            win.errorText = "";
            win.promptError = "";
            win.pskTried = false;
            win.promptedNet = null;

            if (net.known) {
                // 先尝试用 NetworkManager 已保存的配置连接，缺密码时会收到 NoSecrets
                win.startConnect(net);
            } else if (win.isPsk(net.security)) {
                win.openPrompt(net, "");
            } else if (!win.isSecured(net.security)) {
                win.startConnect(net);
            } else {
                win.errorText = "此网络使用 " + win.securityName(net.security) + " 认证，请用 nmtui 连接";
            }
        }

        function submitPassword(pwd) {
            if (!win.promptNet) return;
            if (!pwd || pwd.length === 0) {
                win.promptError = "请输入密码";
                return;
            }
            const net = win.promptNet;
            win.promptedNet = net;
            win.pskTried = true;
            win.promptNet = null;
            win.promptError = "";
            win.pendingNet = net;
            net.connectWithPsk(pwd);
        }

        function cancelConnect() {
            if (win.pendingNet) {
                const net = win.pendingNet;
                win.pendingNet = null;
                if (!net.connected) net.disconnect();
            }
            win.closePrompt();
        }

        function disconnectNet(net) {
            win.errorText = "";
            if (win.pendingNet === net) win.pendingNet = null;
            if (win.promptNet === net) win.closePrompt();
            net.disconnect();
        }

        function handleFailure(net, reason) {
            if (win.pendingNet === net) win.pendingNet = null;
            if (reason === ConnectionFailReason.NoSecrets && win.isPsk(net.security)) {
                const tried = win.pskTried && win.promptedNet === net;
                win.openPrompt(net, tried ? "密码错误，请重试" : "此网络需要密码");
            } else {
                win.errorText = win.reasonText(reason);
            }
        }

        function handleConnected(net) {
            if (win.pendingNet === net) win.pendingNet = null;
            if (win.promptNet === net) win.closePrompt();
            if (win.promptedNet === net) {
                win.promptedNet = null;
                win.pskTried = false;
            }
            if (net.connected) {
                win.errorText = "";
                win.promptError = "";
            }
        }

        function rescan() {
            if (!win.wifiDevice) return;
            win.wifiDevice.scannerEnabled = false;
            rescanTimer.restart();
        }

        function setWifi(on) {
            win.errorText = "";
            Networking.wifiEnabled = on;
            if (on) {
                win.scanStarted = false;
                if (win.wifiDevice) win.rescan();
            } else {
                win.pendingNet = null;
                win.closePrompt();
            }
        }

        // 等设备出现后开启扫描；扫描结果会自动更新 networks
        Timer {
            interval: 400
            repeat: true
            running: true
            onTriggered: {
                if (win.wifiDevice && !win.scanStarted) {
                    win.wifiDevice.scannerEnabled = true;
                    win.scanStarted = true;
                } else if (!win.wifiDevice) {
                    win.scanStarted = false;
                }
            }
        }

        Timer {
            id: rescanTimer
            interval: 250
            onTriggered: {
                if (win.wifiDevice) win.wifiDevice.scannerEnabled = true;
            }
        }

        // ---------- 点击外部关闭 ----------
        Item {
            id: catcher
            anchors.fill: parent

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: Qt.quit()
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

            // 吞掉弹窗空白区域的点击，避免落到 catcher 上
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: mouse => mouse.accepted = true
            }

            Keys.onEscapePressed: event => {
                if (win.promptNet) win.closePrompt();
                else Qt.quit();
                event.accepted = true;
            }

            Component.onCompleted: popup.forceActiveFocus()

            // 图标按钮
            component IconBtn: Rectangle {
                id: btn
                property string glyph: ""
                property string tip: ""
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
                        text: win.wifiOn ? "󰤨" : "󰤭"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        color: win.wifiOn ? "#89b4fa" : "#6c7086"
                    }

                    Text {
                        text: "Wi-Fi"
                        color: "#cdd6f4"
                        font.family: "Noto Sans CJK SC"
                        font.pixelSize: 15
                        font.bold: true
                    }

                    Item { Layout.fillWidth: true }

                    // 扫描按钮
                    IconBtn {
                        glyph: "󰑐"
                        highlighted: win.wifiDevice ? win.wifiDevice.scannerEnabled : false
                        onClicked: win.rescan()
                    }

                    // 开关
                    Rectangle {
                        width: 40
                        height: 22
                        radius: 11
                        color: win.wifiOn ? "#89b4fa" : "#45475a"

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            y: 3
                            x: win.wifiOn ? 21 : 3
                            color: win.wifiOn ? "#1e1e2e" : "#cdd6f4"

                            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.setWifi(!win.wifiOn)
                        }
                    }

                    IconBtn {
                        glyph: "󰅖"
                        onClicked: Qt.quit()
                    }
                }

                // ---------- 错误提示 ----------
                Rectangle {
                    visible: win.errorText.length > 0
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 8
                    color: "#33f38ba8"

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: Text.AlignVCenter
                        text: win.errorText
                        color: "#f38ba8"
                        font.family: "Noto Sans CJK SC"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: win.errorText = ""
                    }
                }

                // ---------- 列表区 ----------
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Wi-Fi 关闭状态
                    Column {
                        visible: !win.wifiOn
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰤭"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 36
                            color: "#6c7086"
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: win.hasHardware ? "Wi-Fi 已关闭" : "未检测到无线网卡"
                            color: "#a6adc8"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 13
                        }
                    }

                    // 扫描中 / 无网络
                    Column {
                        id: scanningCol
                        visible: win.wifiOn && listView.count === 0
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰑐"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 32
                            color: "#89b4fa"

                            RotationAnimator on rotation {
                                from: 0
                                to: 360
                                duration: 1200
                                loops: Animation.Infinite
                                running: scanningCol.visible
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "正在扫描附近的 Wi-Fi…"
                            color: "#a6adc8"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 13
                        }
                    }

                    ListView {
                        id: listView
                        visible: win.wifiOn
                        anchors.fill: parent
                        clip: true
                        spacing: 4
                        model: win.networks
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            readonly property var net: modelData.net

                            width: ListView.view.width
                            height: 46
                            radius: 8
                            color: modelData.connected
                                ? "#283447"
                                : (rowMa.containsMouse ? "#313244" : "transparent")
                            border.width: modelData.connected ? 1 : 0
                            border.color: "#89b4fa"

                            MouseArea {
                                id: rowMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: modelData.connected ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: {
                                    if (!modelData.connected) win.handleClick(row.net);
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 8
                                spacing: 10

                                Text {
                                    text: win.signalIcon(row.modelData.signal)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 16
                                    color: row.modelData.connected ? "#a6e3a1" : "#a6adc8"
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        text: row.modelData.name
                                        color: "#cdd6f4"
                                        font.family: "Noto Sans CJK SC"
                                        font.pixelSize: 13
                                        font.bold: row.modelData.connected
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: row.modelData.connecting || (row.modelData.known && !row.modelData.connected)
                                        text: row.modelData.connecting ? "连接中…" : "已保存"
                                        color: row.modelData.connecting ? "#f9e2af" : "#6c7086"
                                        font.family: "Noto Sans CJK SC"
                                        font.pixelSize: 10
                                    }
                                }

                                Text {
                                    visible: row.modelData.secured
                                    text: "󰌾"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    color: "#6c7086"
                                }

                                Text {
                                    visible: row.modelData.connected
                                    text: "已连接"
                                    color: "#a6e3a1"
                                    font.family: "Noto Sans CJK SC"
                                    font.pixelSize: 11
                                }

                                Rectangle {
                                    visible: row.modelData.connected
                                    width: 42
                                    height: 24
                                    radius: 6
                                    color: disMa.containsMouse ? "#f38ba8" : "#45475a"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "断开"
                                        color: disMa.containsMouse ? "#1e1e2e" : "#cdd6f4"
                                        font.family: "Noto Sans CJK SC"
                                        font.pixelSize: 11
                                    }

                                    MouseArea {
                                        id: disMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.disconnectNet(row.net)
                                    }
                                }
                            }

                            Connections {
                                target: row.net

                                function onConnectionFailed(reason) {
                                    win.handleFailure(row.net, reason);
                                }

                                function onConnectedChanged() {
                                    win.handleConnected(row.net);
                                }
                            }
                        }
                    }
                }

                // ---------- 底部提示 ----------
                Text {
                    visible: win.wifiOn
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "左键网络以连接 · Esc 关闭"
                    color: "#585b70"
                    font.family: "Noto Sans CJK SC"
                    font.pixelSize: 10
                }
            }

            // ---------- 密码弹层 ----------
            Rectangle {
                id: promptLayer
                anchors.fill: parent
                radius: popup.radius
                color: "#1e1e2e"
                visible: win.promptNet !== null
                z: 10

                Keys.onEscapePressed: event => {
                    win.closePrompt();
                    event.accepted = true;
                }

                onVisibleChanged: {
                    if (visible) {
                        passwordField.text = "";
                        passwordField.forceActiveFocus();
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "󰌾"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 18
                            color: "#89b4fa"
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "连接到 Wi-Fi"
                            color: "#cdd6f4"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 15
                            font.bold: true
                        }

                        IconBtn {
                            glyph: "󰅖"
                            onClicked: win.closePrompt()
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: win.promptNet ? win.promptNet.name : ""
                        color: "#cdd6f4"
                        font.family: "Noto Sans CJK SC"
                        font.pixelSize: 17
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Text {
                        text: "输入密码"
                        color: "#a6adc8"
                        font.family: "Noto Sans CJK SC"
                        font.pixelSize: 12
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        TextField {
                            id: passwordField
                            Layout.fillWidth: true
                            height: 38
                            placeholderText: "Wi-Fi 密码"
                            placeholderTextColor: "#585b70"
                            color: "#cdd6f4"
                            selectionColor: "#89b4fa"
                            selectedTextColor: "#1e1e2e"
                            echoMode: showPwd.checked ? TextInput.Normal : TextInput.Password
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 13
                            leftPadding: 10
                            rightPadding: 10
                            verticalAlignment: TextInput.AlignVCenter
                            background: Rectangle {
                                radius: 8
                                color: "#181825"
                                border.width: 1
                                border.color: passwordField.activeFocus ? "#89b4fa" : "#45475a"
                            }
                            onAccepted: win.submitPassword(passwordField.text)
                            Keys.onEscapePressed: event => {
                                win.closePrompt();
                                event.accepted = true;
                            }
                        }

                        Rectangle {
                            width: 58
                            height: 38
                            radius: 8
                            color: showMa.containsMouse ? "#45475a" : "#313244"

                            Text {
                                anchors.centerIn: parent
                                text: showPwd.checked ? "隐藏" : "显示"
                                color: "#a6adc8"
                                font.family: "Noto Sans CJK SC"
                                font.pixelSize: 11
                            }

                            MouseArea {
                                id: showMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: showPwd.checked = !showPwd.checked
                            }
                        }

                        QtObject {
                            id: showPwd
                            property bool checked: false
                        }
                    }

                    Text {
                        visible: win.promptError.length > 0
                        Layout.fillWidth: true
                        text: win.promptError
                        color: "#f38ba8"
                        font.family: "Noto Sans CJK SC"
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            width: 72
                            height: 34
                            radius: 8
                            color: cancelMa.containsMouse ? "#45475a" : "#313244"

                            Text {
                                anchors.centerIn: parent
                                text: "取消"
                                color: "#cdd6f4"
                                font.family: "Noto Sans CJK SC"
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: cancelMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.closePrompt()
                            }
                        }

                        Rectangle {
                            width: 84
                            height: 34
                            radius: 8
                            color: connectMa.containsMouse ? "#a7c8ff" : "#89b4fa"

                            Text {
                                anchors.centerIn: parent
                                text: "连接"
                                color: "#1e1e2e"
                                font.family: "Noto Sans CJK SC"
                                font.pixelSize: 12
                                font.bold: true
                            }

                            MouseArea {
                                id: connectMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.submitPassword(passwordField.text)
                            }
                        }
                    }
                }
            }
        }
    }
}
