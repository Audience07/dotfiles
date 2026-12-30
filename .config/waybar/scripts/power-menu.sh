#!/bin/sh
choice=$(printf '%s\n' "休眠" "重启" "关机" "退出 niri" | fuzzel --dmenu --prompt "电源  ")
case "$choice" in
  休眠) systemctl suspend ;;
  重启) systemctl reboot ;;
  关机) systemctl poweroff ;;
  "退出 niri") niri msg action quit ;;
esac
