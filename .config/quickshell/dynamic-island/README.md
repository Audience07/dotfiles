# Quickshell Dynamic Island（轻量版）

**保留现有 Waybar，只额外加一颗灵动岛。** Quickshell 不再接管整条顶栏，只负责屏幕顶部正中的这一颗胶囊：媒体实时活动、音量 HUD。Waybar 的工作区、Mpris、托盘、CPU/内存/磁盘/网络/音量/电池/时钟全部原样保留。

**风格与 Waybar 对齐**：直接沿用 `waybar/style.css` 的配色和字体 —— 背景 `#1e1e2e` @ 90%（`#E61E1E2E`）、前景 `#cdd6f4`、强调色 Catppuccin 蓝 `#89b4fa` / 绿 `#a6e3a1`、`JetBrainsMono Nerd Font`、无高光无阴影的扁平外观；展开态圆角 16 px，和 Waybar 里 `#mpris` 的 `border-radius: 16px` 一致。

配置目录：`~/.config/quickshell/dynamic-island/`

## 三种状态

| 状态 | 尺寸（逻辑 px） | 触发方式 | 显示内容 |
| --- | --- | --- | --- |
| `compact` | 252 × 26 | 默认 | 当前歌曲封面 + 曲名 + 实时均衡器；没有播放器时改为「日历图标 + 日期 + 时间」 |
| `volume` | 288 × 26 | 未悬停 / 未固定时，音量被外部改变（音量键、耳机、`wpctl`） | 扬声器图标 + 蓝色音量条 + 百分比，约 1.5 秒后自动收起 |
| `full` | 428 × 240 | 鼠标在岛上停留 110 ms、点击固定、或 IPC `open` | 媒体卡（或大时钟）+ 进度条/播放控制 + 音量条（仅此而已，系统状态继续看 Waybar） |

只保留了灵动岛相关代码：CPU/内存轮询、niri 工作区订阅、托盘、蓝牙、网络、电池等模块全部移除，所以没有后台轮询脚本，也没有额外的 `niri msg` 常驻进程。

## 位置与层级

- 一个小型 `PanelWindow`：锚定顶部（全屏宽度、全屏高度但完全透明），`exclusionMode: Ignore`，**不占用任何窗口区域**；窗口占位仍由 Waybar 的 26 px exclusive zone 决定。
- 层级为 `WlrLayer.Overlay`，所以无论 Waybar 何时重启，灵动岛都稳定盖在它上面。
- **高度对齐 Waybar**：`compact` 和 `volume` 高度都是 26 px，与 Waybar 的 `height: 26` 完全一致；`topMargin: 0`，上下边缘和 Waybar 齐平，不再向下凸出。展开态 `full` 仍从同一上边缘开始向下覆盖窗口（428 × 240，圆角 16 px）。Waybar 的 `modules-center` 当前为空，所以中间没有内容被遮住。
- 通过 `mask` 实现点击穿透：未固定时只有胶囊本身接收鼠标事件；固定时临时捕获一次全屏外点击用于收起。

## 交互一览

- **悬停**：停留 110 ms 后展开为 `full`；移出后自动收起。
- **点击岛内空白处**：固定展开；再点取消固定（移出后收起）。
- **关闭按钮（右上角 ×）**：立即收起。
- **固定后点击岛外任意位置**：立即收起（透明捕获层只吃这一下）。
- **媒体卡**：播放/暂停、上一首/下一首、点按/拖动进度条跳转、点封面 `raise` 播放器窗口。
- **音量条**：点按/拖动跳转，滚轮 ±5%，点左侧扬声器静音/取消静音。
- **没有播放器时**：变成「今日」大时钟 + 日期 + 「暂无播放」卡片，不显示播放控制。
- 鼠标在岛上时展开面板已经带音量条，所以不再重复弹音量 HUD；HUD 只在鼠标不在岛上、音量被外部改变时出现。

## IPC 控制

```bash
qs -c dynamic-island ipc call dynamic-island open
qs -c dynamic-island ipc call dynamic-island close
qs -c dynamic-island ipc call dynamic-island toggle
qs -c dynamic-island ipc call dynamic-island state     # compact / volume / full
```

可选的 niri 快捷键（没有自动写入 `binds`）：

```kdl
Mod+Shift+D { spawn-sh "qs -c dynamic-island ipc call dynamic-island toggle"; }
```

## 文件结构（14 个文件，含 README）

```
~/.config/quickshell/dynamic-island/
├── shell.qml                  # 入口：每个屏幕实例化一个 IslandWindow
├── IslandWindow.qml           # 透明 overlay PanelWindow + mask + 捕获层 + 服务实例
├── Theme.js                   # 从 waybar/style.css 对齐的 Catppuccin 配色 / JetBrains Mono / 图标
├── README.md
├── components/
│   ├── DynamicIsland.qml      # 三态状态机、尺寸/圆角动画、Hover/点击、IPC
│   ├── IslandCompact.qml      # 252×26 收起态（与 Waybar 同高）
│   ├── IslandVolume.qml       # 288×26 音量 HUD（与 Waybar 同高）
│   ├── IslandExpanded.qml     # 428×240 展开面板（圆角 16 px）：媒体/大时钟 + 音量条
│   ├── Equalizer.qml          # 四柱均衡器（仅播放时 105 ms 步进）
│   ├── MediaArt.qml           # 圆角封面 + 网络图片加载 + 渐变占位图
│   ├── SeekBar.qml            # 可拖动播放进度条
│   └── VolumeSlider.qml       # 可拖动/滚轮音量条
└── services/
    ├── MediaService.qml       # MPRIS；过滤 playerctld，优先正在播放的播放器
    └── AudioService.qml       # PipeWire 默认输出（PwObjectTracker 绑定）
```

## 运行与调试

已经写入 niri 自启（和 Waybar 并存），当前会话里也已启动。

```bash
# 前台看日志
qs -c dynamic-island

# 后台运行
setsid qs -c dynamic-island --no-color > /tmp/quickshell-island.log 2>&1 < /dev/null &

# 当前实例
qs list --all
```

## 修改清单（相对最初状态）

### 1. 新增

整个目录 `~/.config/quickshell/dynamic-island/`（上面 14 个文件，含 README）。此前 `~/.config/quickshell/` 不存在。

### 2. 修改的已有文件

只改了 `~/.config/niri/config.kdl` 的启动项：保留 Waybar，在它后面**新增一行** Quickshell 自启。

```diff
  // This line starts waybar, a commonly used bar for Wayland compositors.
  spawn-at-startup "waybar"
+ // Quickshell Dynamic Island overlay (runs alongside waybar, does not replace it).
+ spawn-at-startup "qs" "-c" "dynamic-island"
  spawn-at-startup "mako"
```

- 已用 `niri validate -c ~/.config/niri/config.kdl` 校验通过。
- `~/.config/waybar/config.jsonc`、`~/.config/waybar/style.css` 等 Waybar 配置**没有改动**。
- `~/dotfiles` 仓库没有改动。
- 之前「整条顶栏换成 Quickshell」的方案已撤回：Waybar 的启动项已恢复，`BarWindow.qml`、左右翼、托盘、工作区、系统统计等多余文件已删除。

### 3. 运行时状态

- Waybar 正在运行（`waybar` 进程）。
- 灵动岛正在运行（`qs -c dynamic-island` 进程）。
- 没有改动 mako；通知继续由 mako 处理。
- 测试时临时改过的音量已恢复为 25%，工作区已切回原来的工作区 2，鼠标停在无关的窗口区域。

## 回滚

```bash
# 停止灵动岛；无需恢复 Waybar，它一直在运行
pkill -x qs

# 编辑 ~/.config/niri/config.kdl，删掉下面两行即可：
#   // Quickshell Dynamic Island overlay ...
#   spawn-at-startup "qs" "-c" "dynamic-island"

# 可选：删除整个配置目录
rm -rf ~/.config/quickshell/dynamic-island
```

## 依赖

- `quickshell` 0.3.2（已安装）
- PipeWire（音量）与任意 MPRIS 播放器（当前是 musicfox）
- 字体：`JetBrainsMono Nerd Font`（图标）、`Noto Sans CJK SC`（界面文字）
- 不再依赖：niri IPC、UPower、NetworkManager、BlueZ、fuzzel、alacritty、btop、nmtui、pavucontrol、`power-menu.sh`、`sysstats.sh`

## 说明与注意

- 验证环境：niri + eDP-1 1280×853 @ scale 1.5（单屏）。代码按屏幕实例化（`Variants { model: Quickshell.screens }`），但未在双屏上实测。
- 高度按当前 Waybar 的 `height: 26` 对齐（`topMargin: 0`，`compact` / `volume` 均为 26 px）；如果以后修改 Waybar 高度，需要同步改 `DynamicIsland.qml` 里的 `compactHeight`、`volumeHeight` 以及 `IslandWindow.qml` 的 `topMargin`。Waybar 的 `modules-center` 建议保持为空。
- Quickshell 启动日志会有一条 `built against Qt 6.12.0 but the system has updated to Qt 6.12.1` 的警告，是 Arch 打包版本与系统 Qt 小版本不一致造成的，仅警告级别，不影响使用。
- 专辑封面来自 MPRIS 的 `trackArtUrl`（可能是网络图片），加载失败时自动显示渐变 + 音符占位图。
- 同机存在 `musicfox` 与 `playerctld` 两个 MPRIS 条目时，`MediaService` 会自动忽略 `playerctld` 代理并优先选择正在播放的播放器。
