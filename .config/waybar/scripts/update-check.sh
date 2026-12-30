#!/bin/sh
# 检查官方仓库中可升级的软件包（基于本地同步的数据库）
count=$(pacman -Qu 2>/dev/null | wc -l | tr -d ' ')
if [ "$count" -gt 0 ]; then
  printf '{"text":"󰚰 %s","tooltip":"%s 个可用更新\\n左键：在终端中更新"}\n' "$count" "$count"
else
  printf '{"text":""}\n'
fi
