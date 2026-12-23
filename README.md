# Lepton (Android TV) — Armada OS 的 TV APK 兼容层

> An Android TV APK compatibility layer for Valve's Lepton on Armada OS.

让只接受 Android TV 环境的 APK，在 Armada OS 上通过 Valve 的 Lepton（Android 11
guest）运行。本层不是完整的 Android TV 系统。

已验证环境：

- AYN Odin 3，Armada OS `20261109`
- Lepton `v3.3.11`（rootfs `v3.3.10`），Steam app `3029110`
- 网易 UU 远程 TV 版 `3.5.0`（**APK 由用户自行获取，本仓库不包含**）

## 这个兼容层做了什么

- **TV 路径识别**：在 guest 中移除 `android.hardware.touchscreen`，保留
  `android.hardware.faketouch`。TV APK 通常会以
  `!hasSystemFeature(touchscreen)` 判断自己是否在 TV 上，因此会进入 TV 界面。
  本层**不添加** `leanback` / `television`：在 Lepton 的手机版 SystemUI 上启用 TV
  UiMode 会导致 SystemUI 崩溃。详见
  [技术说明](docs/technical-notes.zh.md)。
- **只挂载 Steam 请求的 APK**：Steam 传入的 APK 会先放入内容寻址的独立暂存目录，
  避免同目录下多个同包名 APK（例如手机版与 TV 版）被 Lepton 选错。
- **修复 hwcomposer**：去掉 Armada overlay 中较旧的
  `hwcomposer.waydroid.so` / `libhwc2on1adapter.so`，改用 Valve rootfs 中支持
  `lepton.active_app_id` 的新版，避免 Steam 一直停在启动转圈画面。
- **导航栏与焦点**：加入 Android 11 的导航模式 RRO，默认手势导航，并彻底隐藏
  底部导航栏；同时禁用 framework 默认焦点高亮，避免全屏获取手柄焦点的 View
  被半透明白色覆盖。只影响使用本 TV 工具的应用 guest。
- **不修改原工具**：原 `lepton-armada`、Valve Lepton 安装目录和 Android 镜像
  保持原样。派生工具与暂存目录在用户目录
  `~/.local/share/lepton-tv/` 下，由 wrapper 按文件哈希自动重建。

## 环境要求

- Armada OS，Steam 已安装并登录。
- Steam 中已安装 **Lepton**（Steam app `3029110`）。
- 已安装 Armada 的 `lepton-armada` 兼容工具（其中应包含 `liblepton.sh` 与
  `overlay/`）。通常路径为
  `/usr/share/steam/compatibilitytools.d/lepton-armada`。
- Bash 与常见 coreutils 工具。
- 需要自己准备目标 TV APK。当前只测试了网易 UU 远程 TV 3.5.0；不同 APK 的 TV
  判断条件可能不同。
- 在 Armada OS `20261109` + Lepton 3.3.11 上，如果启动时报
  `crun: setrlimit 'RLIMIT_NICE': Operation not permitted`，需要给运行用户增加
  `nice` 限制。见下文“主机上的 RLIMIT_NICE 修复”。

## 安装

```bash
git clone https://github.com/ZH-B/lepton-tv-compat.git
cd lepton-tv-compat
./install.sh
```

`install.sh` 会把 `lepton-tv/` 复制到：

```text
~/.local/share/Steam/compatibilitytools.d/lepton-tv
```

如果目标已经存在，会先把它改名为 `lepton-tv.bak-<时间>`，不会直接删除。安装
脚本还会检查 Armada 的 `lepton-armada` 是否存在；如果缺失会打印警告。完成后
**重启 Steam**。

手动安装等效于：

```bash
mkdir -p ~/.local/share/Steam/compatibilitytools.d
cp -a lepton-tv ~/.local/share/Steam/compatibilitytools.d/
```

## 使用

1. 在 Steam 桌面模式中，把目标 TV APK 作为非 Steam 游戏添加入库（或使用已有
   快捷方式）。
2. 右键该快捷方式 → 属性 → 兼容性 → 强制使用兼容工具 → **Lepton (Android TV)**。
3. 重启 Steam 后，从游戏模式启动。
4. 第一次启动会生成派生工具，可能稍慢；之后复用。

更新兼容层：

```bash
git pull
./install.sh      # 旧目录会被备份，然后重启 Steam
```

## 主机上的 RLIMIT_NICE 修复

如果 Lepton 3.3.11 因 `RLIMIT_NICE` 启动失败，在主机（不是 guest）添加以下 PAM
limits：

```text
# /etc/security/limits.d/60-armada-gaming.conf
# Lepton 3.3.11+ asks for --ulimit nice=20:20; PAM nice 0 gives RLIMIT_NICE=20
armada - nice 0
```

把 `armada` 换成实际运行 Steam 的用户名；重新登录/重启后生效。示例文件见
[host/60-armada-gaming.conf](host/60-armada-gaming.conf)。

## 已知限制

- **不是完整的 Android TV 环境。** 不会声明 `android.software.leanback` 或
  `android.hardware.type.television`，因此只检查 leanback 的 APK 不会被识别成 TV。
- **外接第二屏不支持。** 去掉 Armada 旧 hwcomposer 的代价是
  `waydroid.wayland_display_ext` 外接屏功能失效。
- **依赖特定版本。** 这是针对 Armada OS 20261109 + Lepton 3.3.11 做的
  wrapper。Armada/Valve 升级后可能需要重建 overlay 或调整 guest patch。
- **导航栏被隐藏。** 本层默认手势导航并把导航栏尺寸设为 `0dp`。退出应用需要
  手柄或 Steam 按键；如果不想隐藏导航栏，需要修改
  [nav-overlays](nav-overlays/README.md) 的 dimen 并重新构建 APK。
- **Lepton 镜像内的 Settings 问题。** “设置 → 系统 → 手势”会因缺少 LineageParts
  的 `touchscreen_gesture_settings` 而崩溃，这是原镜像的问题；该系统导航设置可以
  从“设置 → 无障碍 → 系统导航”进入。
- **Steam 启动转圈不一定是本层的问题。** 如果应用已在运行时再次点击开始，
  Steam 会弹出“游戏已在运行”模态框，此时关闭弹窗或先停止游戏即可。
- 不提供任何目标 APK、登录账号、二维码或第三方账号凭据。

## 仓库结构

```text
lepton-tv/            Steam 兼容工具（wrapper、VDF、guest overlay）
nav-overlays/         AOSP Android 11 导航模式 RRO 的源码、签名密钥与构建 APK
scripts/              可选主机辅助脚本
host/                 主机 limits.d 示例
docs/                 技术说明
install.sh            安装到用户级 Steam compatibilitytools.d
NOTICE.md             第三方组件与许可声明
```

`lepton-tv/lepton` 的主机 wrapper 基于 [armada-os/armada](https://github.com/armada-os/armada)
的 `lepton-armada` launcher（`packages/lepton/files/lepton-armada`）修改，
许可证及上游署名见 [NOTICE.md](NOTICE.md)。

## 排障

- 找不到兼容工具：先确认安装目录是
  `~/.local/share/Steam/compatibilitytools.d/lepton-tv`，然后**重启 Steam**。
- 应用显示“此版本无法在手机运行”：该 APK 不只是通过无触摸屏判断 TV，需要额外
  的 TV feature；这不属于本层能覆盖的范围。
- 看 Lepton 启动日志：
  `~/.local/share/Steam/logs/lepton-steamlaunch-<AppID>.log`（或
  `~/.steam/steam/logs/` 下的同名文件）。
- 报告问题时请附上 Armada OS/Lepton 版本、目标 APK 版本、日志片段；不要附
  登录二维码、账号凭据或含个人信息的截图。

## 许可与致谢

本仓库中的兼容层代码按 **GPL-3.0-or-later** 发布，完整条款见
[LICENSE](LICENSE)。其中：

- `lepton-tv/lepton` 包含来自 ArmadaOS `lepton-armada`（GPL-2.0-or-later）的代码；
- `nav-overlays/` 基于 Android 11 AOSP 的导航模式 RRO（Apache-2.0）；
- Valve 的 Lepton、网易 UU 远程均未包含在本仓库中。

详细署名与许可证副本见 [NOTICE.md](NOTICE.md) 和 [licenses/](licenses/)。本项目是
非官方社区项目，与 Armada、Valve、NetEase 无关联。

### English summary

An Android TV APK compatibility layer for Valve's Lepton on Armada OS. It hides the
touchscreen feature, fixes Lepton 3.3.x hwcomposer and APK selection, adds Android TV
navigation settings, hides the navigation bar, and disables the framework's default
focus highlight. Requires Armada's `lepton-armada` launcher and Steam's Lepton; no
third-party APKs, screenshots, or credentials are included. Install with
`./install.sh`, restart Steam, then select **Lepton (Android TV)** for your TV APK.
Licensed GPL-3.0-or-later; see [NOTICE.md](NOTICE.md) for upstream components.
