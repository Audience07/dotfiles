#!/bin/sh
# 切换 Quickshell Wi-Fi 小窗：已打开则关闭，未打开则启动
if qs list -c wifi-popup 2>/dev/null | grep -q '^Instance '; then
  qs kill -c wifi-popup >/dev/null 2>&1
else
  qs -d -c wifi-popup >/tmp/quickshell-wifi-popup.log 2>&1 < /dev/null
fi
