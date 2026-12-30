#!/bin/sh
# 切换 Quickshell 音量小窗：已打开则关闭，未打开则启动
if qs list -c volume-popup 2>/dev/null | grep -q '^Instance '; then
  qs kill -c volume-popup >/dev/null 2>&1
else
  qs -d -c volume-popup >/tmp/quickshell-volume-popup.log 2>&1 < /dev/null
fi
