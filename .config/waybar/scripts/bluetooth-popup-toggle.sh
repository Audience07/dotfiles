#!/bin/sh
# 切换 Quickshell 蓝牙小窗：已打开则关闭，未打开则启动
if qs list -c bluetooth-popup 2>/dev/null | grep -q '^Instance '; then
  qs kill -c bluetooth-popup >/dev/null 2>&1
else
  qs -d -c bluetooth-popup >/tmp/quickshell-bluetooth-popup.log 2>&1 < /dev/null
fi
