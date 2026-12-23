# 技术说明

这篇说明记录 Lepton (Android TV) 兼容层的几个关键决定，便于维护和排查。测试
环境为 Armada OS `20261109`、Lepton `v3.3.11`（rootfs `v3.3.10`）、Android 11
guest，以及目标 TV APK（网易 UU 远程 TV 3.5.0）。

## 1. 为什么隐藏 touchscreen，而不是添加 leanback

目标 APK 的 TV 判断逻辑类似：

```text
isTv = hasSystemFeature("android.software.leanback")
     || hasSystemFeature("android.hardware.type.television")
     || !hasSystemFeature("android.hardware.touchscreen")
```

Lepton 默认声明了 touchscreen。添加 `android.software.leanback` 会把 guest 的
UiMode 切换到 TV（`mCurUiMode=0x14`），但 Lepton rootfs 里的 SystemUI 是手机版，
会出现 `StatusBarKeyguardViewManager` 空指针崩溃，应用窗口也拿不到 surface。

因此本层走反方向：删除 `android.hardware.touchscreen`，保留
`android.hardware.faketouch`。此外 `handheld_core_hardware.xml` 也声明了
touchscreen，需要从已安装的 rootfs 重新生成一份去掉该 feature 的文件，放在
TV 工具的 overlay 中。这样 TV APK 会走自己的 TV 代码路径，同时 UiMode 仍是普通
模式（`0x11`），SystemUI 不崩。

这只对使用“无触摸屏”判断的 APK 有效。本层不提供 Leanback Launcher、TV
SystemUI，也不是完整的 Android TV 系统。

## 2. APK 选择与 base.apk

Armada 的 `liblepton/mounting.sh` 在 APK 所在目录有多个同包名 `.apk` 时，会把
匹配到的最后一个 APK 当作 `BASE_APK`，所以 `~/Downloads` 里同时有手机版和 TV 版
时容易挂载错版本。

TV wrapper 在调用 Lepton 前做两件事：

1. 把 Steam 传入的那个 APK 复制到 `~/.local/share/lepton-tv/apk-stage/<hash>/`，
   每个暂存目录只放一个 APK；目录按文件名和内容哈希寻址，可以复用。
2. 保留原文件名交给 Lepton。如果原文件就叫 `base.apk`，则改名为
   `app-<hash>.apk`。

第 2 点的原因是 Armada 生成的 guest `/system/bin/cmd` 会在安装后执行
`find /data/steam_app -name '*.apk' -delete`。若暂存文件叫 `base.apk`，它会被
这个步骤删掉，接着挂载 `/data/steam_app/base.apk` 时就会
`No such file or directory`。

## 3. hwcomposer 与 Steam 启动转圈

Lepton 3.3.x 的新版 `hwcomposer.waydroid.so` 使用 `lepton.active_app_id`
决定 gamescope 应该显示哪个应用窗口（`lepton_active_app_mode`）。Armada 的
tool overlay 中仍带有较旧的 `hwcomposer.waydroid.so` 与
`libhwc2on1adapter.so`，它们不包含这段逻辑。结果是 Android 里的应用虽然已经
启动（通过 ADB 截图可以看见应用界面），但 gamescope 看不到应用窗口，Steam
一直停留在启动转圈画面。

TV wrapper 在复制完 Armada overlay 后删除这两个旧文件，让 Lepton 使用 Valve
rootfs 自带的新版本。验证方式：

```bash
gamescopectl focus_info
# journal 里应出现：
#   focus: Focused app property: <app id>
#   Global focus window: ... appID=<app id>
```

代价：Armada 旧版 hwcomposer 支持 `waydroid.wayland_display_ext` 外接第二屏，
Valve 新版本没有这个功能；使用本层后外接第二屏会失效。

原 `lepton-armada` 工具也可以使用 `scripts/fix-lepton-hwc.sh` 清理它的派生
overlay 中的旧文件（Armada/Lepton 更新重建派生工具后需重新运行）。

## 4. 导航栏：默认手势并隐藏

本层为 TV 工具添加了 Android 11 AOSP 的三个导航模式 RRO：

```text
com.android.internal.systemui.navbar.gestural
com.android.internal.systemui.navbar.twobutton
com.android.internal.systemui.navbar.threebutton
```

这些包是非静态 RRO，放在 `/system/product/overlay`；首次启动脚本
`/vendor/bin/lepton_tv_nav_default.sh` 会在每个新 app context 第一次启动时
启用 `gestural` overlay、把 `settings secure navigation_mode` 设为 2，并写入
`/data/system/lepton_tv_nav_default.done`。之后的启动不会再覆盖用户在设置里选的
模式。脚本由 `/vendor/etc/init/lepton_tv_nav_default.rc` 在
`sys.boot_completed=1` 时执行。

**隐藏导航栏**没有使用 `config_showNavigationBar=false`：

- 一个带该 bool 的静态 RRO 能被 package manager 扫描到，但在 overlay manager
  里是 `STATE_NO_IDMAP`，没有生效。
- 因此改为在三个导航模式 overlay 中覆写下面的 dimen 为 `0dp`：
  `navigation_bar_height`、`navigation_bar_height_landscape`、
  `navigation_bar_width`、`navigation_bar_frame_height`、
  `navigation_bar_gesture_height`。
- 结果：`NavigationBar0` 窗口仍然存在，但高度为 0，不可以见；应用画面铺满
  全屏。`cmd overlay lookup android android:dimen/navigation_bar_height` 应返回
  `0.0dip`。

在 guest 内改导航模式的可用 UI 入口是 **设置 → 无障碍 → 系统导航**。
“设置 → 系统 → 手势”会因缺少 LineageParts 的 `touchscreen_gesture_settings`
抛出 `Part not found`，这是 Lepton 镜像本身的问题；与导航 overlay 无关。

## 5. 全屏发白与默认焦点高亮

UU 远程桌面界面 `TvControlActivity` 使用一个全屏、透明的
`GVDeviceInputView` 接收手柄输入。`dumpsys activity top` 可以看到这个 view
的 flags 中有 `F`（focused）。它需要获得焦点才能接收控制器键事件。

Lepton 的 Android 11 guest 来自手机配置，framework-res 的
`config_useDefaultFocusHighlight=true`。AOSP 的电视机配置在
`values-television/bools.xml` 中把它设为 `false`。因此在这个全屏 view 获得焦点
时，Android 会画默认焦点高亮：一层半透明白色，而它几乎覆盖整个屏幕，看上去像
远程电脑画面整体发白。判断方法：

```bash
adb shell dumpsys activity top | grep -A5 'View Hierarchy'
cmd overlay lookup android android:bool/config_useDefaultFocusHighlight  # 期望 false
```

本层在三个导航模式 overlay 中设置
`<bool name="config_useDefaultFocusHighlight">false</bool>`。这是非静态 RRO，
已验证可以覆盖并生效；远程桌面颜色恢复正常，而手柄输入需要的焦点仍然保留。
这三个 overlay 都在时，切换导航模式也不会重新打开默认焦点高亮。

## 6. Steam 的“游戏已在运行”模态框

如果应用已在运行时再次点“开始游戏”，Steam 会弹出“启动此游戏时发生错误：
游戏已在运行”，并且因为它被认为有 modal window，不把焦点切给应用窗口，
屏幕看起来还停在启动转圈。关闭弹窗或先停止游戏再启动即可，与本层无关。

## 7. 来自 Lepton 3.3.11 的 RLIMIT_NICE 问题

Armada OS 上 rootless crun 可能报：

```text
Error: crun: setrlimit 'RLIMIT_NICE': Operation not permitted: OCI permission denied
```

这是宿主机 PAM 限制的问题。为运行 Steam 的用户增加 `nice` 限制：

```text
/etc/security/limits.d/60-armada-gaming.conf:
armada - nice 0
```

`nice 0` 会让登录会话拿到 `RLIMIT_NICE=20`。重新登录/重启后生效。这个修复
不是 TV 兼容层的一部分，但 Lepton 3.3.11 缺了它可能根本起不来。

## 8. 结果检查

一次成功启动后可以这样检查 guest 的状态：

```bash
# 宿主机
~/.local/share/lepton-tv/tool/lepton ps
gamescopectl focus_info

# guest (ADB 端口由 Lepton 分配；也可以用 Lepton 打印的 adb 端口)
adb shell getprop sys.boot_completed
adb shell dumpsys window | grep mCurrentFocus
adb shell pm list features | grep -E 'touchscreen|faketouch|leanback|television'
adb shell cmd overlay list | grep navbar
```

在目标环境里看到的关键点：

- features 只有 `faketouch`，没有 `touchscreen`；
- override 中启用了一个导航模式 overlay（默认 gestural）；
- gamescope 的 focused app 是目标应用；
- 没有 SystemUI 的 FATAL 异常（可用 `logcat -d | grep 'FATAL EXCEPTION'` 检查）。
