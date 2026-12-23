# AOSP 导航模式 RRO（Lepton TV 兼容层）

这三个 overlay 基于 Android 11 AOSP 的
`packages/overlays/NavigationBarMode*Overlay` 资源（Apache-2.0；署名见仓库根目录
的 [NOTICE.md](../NOTICE.md)），保持标准包名：

- `com.android.internal.systemui.navbar.gestural`
- `com.android.internal.systemui.navbar.twobutton`
- `com.android.internal.systemui.navbar.threebutton`

## 修改内容

- 最低/目标 SDK 设为 30（Android 11 的 AOSP overlay 值）。
- 三个 overlay 都把以下系统 dimen 覆盖为 `0dp`，用于彻底隐藏底部导航栏：
  - `navigation_bar_height`
  - `navigation_bar_height_landscape`
  - `navigation_bar_width`
  - `navigation_bar_frame_height`
  - `navigation_bar_gesture_height`
- 三个 overlay 都设置：

  ```xml
  <bool name="config_useDefaultFocusHighlight">false</bool>
  ```

  原因：Lepton guest 是手机配置（`config_useDefaultFocusHighlight=true`）。
  TV 应用里有些全屏 View（例如远程桌面的输入捕获 View）需要保持焦点才能接收
  手柄输入；在 Android 11 上，这个全屏焦点会触发 framework 默认焦点高亮，以
  半透明白色覆盖整个画面。Android TV 产品默认关闭该高亮。禁用后，手柄输入
  需要的焦点仍然保留，但整屏发白消失。

`config_showNavigationBar=false` 的静态 RRO 尝试没有生成 idmap（overlay manager
状态 `STATE_NO_IDMAP`），没有采用；隐藏导航栏通过上述 dimen 实现。

## 构建

需要 apktool 2.7（或兼容版本，支持 Android 11 framework）、zipalign、apksigner，
以及 Lepton 自带的 `framework-res.apk`。以 Armada OS 默认 Steam 路径为例：

```bash
# 从仓库根目录执行
FRAMEWORK="$HOME/.local/share/Steam/steamapps/common/Lepton/images/rootfs/system/framework/framework-res.apk"
apktool if "$FRAMEWORK"

work="$(mktemp -d)"
cp -a nav-overlays/gestural nav-overlays/twobutton nav-overlays/threebutton "$work/"
for m in gestural twobutton threebutton; do
    apktool b -f "$work/$m" -o "$work/$m-unsigned.apk"
    zipalign -f 4 "$work/$m-unsigned.apk" "$work/$m-aligned.apk"
    apksigner sign --ks nav-overlays/nav-overlay.keystore \
        --ks-pass pass:android --key-pass pass:android --ks-key-alias navoverlay \
        --out "$work/$m-signed.apk" "$work/$m-aligned.apk"
done
```

项目路径含中文时旧版 Java/apktool 可能抛出 `InvalidPathException`，所以上面的
构建先在 ASCII 临时目录进行。签名的密钥是本仓库的
`nav-overlay.keystore`（storepass/keypass：`android`，alias：`navoverlay`）。
它只是自签名调试密钥，不用作安全用途。

按工具需要的文件名复制构建结果：

| 模式 | 源项目 | 目标文件名 |
| --- | --- | --- |
| Gesture | `gestural` | `NavigationBarModeGesturalOverlay.apk` |
| 2-button | `twobutton` | `NavigationBarMode2ButtonOverlay.apk` |
| 3-button | `threebutton` | `NavigationBarMode3ButtonOverlay.apk` |

目标位置是：

```text
lepton-tv/overlay/system/product/overlay/
```

仓库的 `out/` 和 `lepton-tv/overlay/system/product/overlay/` 中保存了本次提交
的构建结果。重新构建后需要重新运行仓库根目录的 `install.sh`（并重启 Steam），
派生工具才会重新生成。
