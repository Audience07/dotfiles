import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Wayland

ShellRoot {
    id: shellRoot

    PanelWindow {
        id: win

        // ---------- 状态 ----------
        readonly property var adapter: Bluetooth.defaultAdapter
        readonly property bool bluetoothOn: adapter ? adapter.enabled : false
        readonly property bool discovering: adapter ? adapter.discovering : false
        property bool scanStarted: false
        property string pendingPair: ""

        readonly property var devices: {
            const a = adapter;
            if (!a) return [];
            const raw = a.devices.values;
            const arr = [];
            for (let i = 0; i < raw.length; i++) {
                const d = raw[i];
                if (!d || d.blocked) continue;
                const name = String(d.name || d.deviceName || d.address || "");
                if (!name) continue;
                arr.push({
                    dev: d,
                    name: name,
                    address: d.address,
                    connected: d.connected,
                    bonded: d.bonded,
                    paired: d.paired,
                    pairing: d.pairing,
                    connecting: d.state === BluetoothDeviceState.Connecting,
                    disconnecting: d.state === BluetoothDeviceState.Disconnecting,
                    busy: d.pairing || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting,
                    batteryAvailable: d.batteryAvailable,
                    battery: d.battery,
                    icon: deviceIcon(d),
                });
            }
            arr.sort((a, b) => {
                if (a.connected !== b.connected) return a.connected ? -1 : 1;
                const aSaved = a.bonded || a.paired;
                const bSaved = b.bonded || b.paired;
                if (aSaved !== bSaved) return aSaved ? -1 : 1;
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
        WlrLayershell.namespace: "quickshell-bluetooth-popup"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        mask: Region {
            Region { item: catcher }
            Region { item: popup }
        }

        // ---------- 工具函数 ----------
        function deviceIcon(dev) {
            const ic = String(dev.icon || "").toLowerCase();
            if (ic.indexOf("headset") >= 0 || ic.indexOf("headphone") >= 0) return "󰋋";
            if (ic.indexOf("mouse") >= 0) return "󰍽";
            if (ic.indexOf("keyboard") >= 0) return "󰌌";
            if (ic.indexOf("phone") >= 0) return "󰏲";
            if (ic.indexOf("speaker") >= 0) return "󰓃";
            return "󰂯";
        }

        function deviceStatus(row) {
            if (row.pairing) return "正在配对…";
            if (row.connecting) return "连接中…";
            if (row.disconnecting) return "断开中…";
            if (row.connected) {
                if (row.batteryAvailable && row.battery >= 0) {
                    const pct = Math.round(Math.max(0, Math.min(1, row.battery)) * 100);
                    return "已连接 · 电量 " + pct + "%";
                }
                return "已连接";
            }
            if (row.bonded || row.paired) return "已配对";
            return row.address;
        }

        // ---------- 操作 ----------
        function rescan() {
            if (!adapter || !adapter.enabled) return;
            adapter.discovering = false;
            rescanTimer.restart();
        }

        function setBluetooth(on) {
            if (!adapter) return;
            if (!on) {
                pendingPair = "";
                scanStarted = false;
            } else {
                scanStarted = false;
            }
            adapter.enabled = on;
        }

        function connectDevice(row) {
            if (!row || row.busy) return;
            const d = row.dev;
            if (row.connected) {
                d.disconnect();
            } else if (row.bonded || row.paired) {
                d.connect();
            } else {
                pendingPair = row.address;
                d.pair();
            }
        }

        function closePopup() {
            if (adapter) adapter.discovering = false;
            Qt.quit();
        }

        Component.onDestruction: {
            if (adapter) adapter.discovering = false;
        }

        Timer {
            interval: 350
            repeat: true
            running: true
            onTriggered: {
                if (!win.adapter) {
                    win.scanStarted = false;
                    return;
                }
                if (!win.adapter.enabled) {
                    win.scanStarted = false;
                    return;
                }
                if (!win.scanStarted) {
                    win.adapter.discovering = true;
                    win.scanStarted = true;
                }
            }
        }

        Timer {
            id: rescanTimer
            interval: 250
            onTriggered: {
                if (win.adapter && win.adapter.enabled)
                    win.adapter.discovering = true;
            }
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
            height: 420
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
                        text: win.bluetoothOn ? "󰂯" : "󰂲"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        color: win.bluetoothOn ? "#89b4fa" : "#6c7086"
                    }

                    Text {
                        text: "蓝牙"
                        color: "#cdd6f4"
                        font.family: "Noto Sans CJK SC"
                        font.pixelSize: 15
                        font.bold: true
                    }

                    Item { Layout.fillWidth: true }

                    IconBtn {
                        glyph: "󰑐"
                        enabled: win.bluetoothOn
                        highlighted: win.discovering
                        onClicked: win.rescan()
                    }

                    Rectangle {
                        width: 40
                        height: 22
                        radius: 11
                        color: win.bluetoothOn ? "#89b4fa" : "#45475a"

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            y: 3
                            x: win.bluetoothOn ? 21 : 3
                            color: win.bluetoothOn ? "#1e1e2e" : "#cdd6f4"

                            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: win.adapter !== null
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.setBluetooth(!win.bluetoothOn)
                        }
                    }

                    IconBtn {
                        glyph: "󰅖"
                        onClicked: win.closePopup()
                    }
                }

                // ---------- 列表区 ----------
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Column {
                        visible: win.adapter === null
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰂲"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 36
                            color: "#6c7086"
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "未检测到蓝牙适配器"
                            color: "#a6adc8"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 13
                        }
                    }

                    Column {
                        visible: win.adapter !== null && !win.bluetoothOn
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "󰂲"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 36
                            color: "#6c7086"
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "蓝牙已关闭"
                            color: "#a6adc8"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 13
                        }
                    }

                    Column {
                        id: scanningCol
                        visible: win.bluetoothOn && listView.count === 0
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
                            text: "正在搜索附近的蓝牙设备…"
                            color: "#a6adc8"
                            font.family: "Noto Sans CJK SC"
                            font.pixelSize: 13
                        }
                    }

                    ListView {
                        id: listView
                        visible: win.bluetoothOn
                        anchors.fill: parent
                        clip: true
                        spacing: 4
                        model: win.devices
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            readonly property var dev: modelData.dev

                            width: ListView.view.width
                            height: 50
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
                                cursorShape: modelData.busy ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: {
                                    if (!modelData.busy) win.connectDevice(modelData);
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 8
                                spacing: 10

                                Text {
                                    text: row.modelData.icon
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 17
                                    color: row.modelData.connected ? "#89b4fa" : "#a6adc8"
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
                                        Layout.fillWidth: true
                                        text: win.deviceStatus(row.modelData)
                                        color: row.modelData.connected
                                            ? "#a6e3a1"
                                            : (row.modelData.busy ? "#f9e2af" : "#6c7086")
                                        font.family: "Noto Sans CJK SC"
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    visible: !row.modelData.busy
                                    width: 48
                                    height: 24
                                    radius: 6
                                    color: actionMa.containsMouse
                                        ? (row.modelData.connected ? "#f38ba8" : "#89b4fa")
                                        : "#45475a"

                                    Text {
                                        anchors.centerIn: parent
                                        text: row.modelData.connected
                                            ? "断开"
                                            : ((row.modelData.bonded || row.modelData.paired) ? "连接" : "配对")
                                        color: actionMa.containsMouse && !row.modelData.connected
                                            ? "#1e1e2e"
                                            : "#cdd6f4"
                                        font.family: "Noto Sans CJK SC"
                                        font.pixelSize: 11
                                    }

                                    MouseArea {
                                        id: actionMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.connectDevice(row.modelData)
                                    }
                                }

                                Text {
                                    visible: row.modelData.busy
                                    text: row.modelData.pairing ? "配对中" : "…"
                                    color: "#f9e2af"
                                    font.family: "Noto Sans CJK SC"
                                    font.pixelSize: 11
                                }
                            }

                            Connections {
                                target: row.dev

                                function onBondedChanged() {
                                    if (row.dev.bonded && !row.dev.connected
                                            && win.pendingPair === row.dev.address) {
                                        win.pendingPair = "";
                                        row.dev.connect();
                                    }
                                }

                                function onPairingChanged() {
                                    if (!row.dev.pairing && !row.dev.bonded
                                            && win.pendingPair === row.dev.address) {
                                        win.pendingPair = "";
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- 底部提示 ----------
                Text {
                    visible: win.bluetoothOn
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "左键连接 / 断开 / 配对 · Esc 关闭"
                    color: "#585b70"
                    font.family: "Noto Sans CJK SC"
                    font.pixelSize: 10
                }
            }
        }
    }
}
