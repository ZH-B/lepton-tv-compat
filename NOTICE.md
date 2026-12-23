# Notices and third-party components

This is an unofficial community project. It is not affiliated with, endorsed by, or
sponsored by Armada, Valve, NetEase, or the Android Open Source Project.

## Lepton (Android TV) layer

Original additions in this repository are released by the lepton-tv-compat
contributors under the GNU General Public License, version 3 or later
(GPL-3.0-or-later); see [LICENSE](LICENSE).

`lepton-tv/lepton` is a modified version of the `lepton-armada` launcher
distributed with ArmadaOS (upstream: <https://github.com/armada-os/armada>,
path `packages/lepton/files/lepton-armada`). Portions are copyright the Armada
contributors and
licensed under GPL-2.0-or-later. Armada's license notice is reproduced at
[licenses/ARMADA-LICENSE.md](licenses/ARMADA-LICENSE.md), and the GPL-2.0 text is
at [licenses/GPL-2.0.txt](licenses/GPL-2.0.txt). The modified launcher is
distributed here under GPL-3.0-or-later, as permitted by the "or later" clause.
The VDF metadata and guest-overlay layout are also adapted from Armada's
`lepton-armada` compatibility tool.

## Android Open Source Project resources

`nav-overlays/gestural`, `nav-overlays/twobutton`, and `nav-overlays/threebutton`
are based on the Android 11 AOSP `packages/overlays/NavigationBarMode*Overlay`
resources (upstream: <https://android.googlesource.com/platform/frameworks/base/+/refs/heads/android11-release/packages/overlays/>). Those resources are copyright The Android Open Source Project and
licensed under Apache License 2.0; the license text is reproduced at
[licenses/Apache-2.0.txt](licenses/Apache-2.0.txt).

Modifications made here:

- minimum and target SDK set to 30;
- navigation bar dimensions overridden to `0dp`;
- `config_useDefaultFocusHighlight` overridden to `false`;
- the overlays are rebuilt and signed with the key in `nav-overlays/`.

The prebuilt APKs in `nav-overlays/out/` and
`lepton-tv/overlay/system/product/overlay/` were built from those sources.

## Valve Lepton and Steam

"Lepton" (Steam app `3029110`), Steam, and SteamOS are Valve software and are not
included in this repository. This project only provides a compatibility-tool
wrapper that uses an already-installed copy. Steam and Lepton are trademarks of
Valve Corporation.

## NetEase UU Remote

NetEase UU Remote is a third-party application and is not included. "UU",
"网易UU远程", and related names are the property of their respective owners. The
layer was tested with version 3.5.0 of the TV APK; users must obtain the APK
themselves and comply with its license. No screenshots of the application, login
QR codes, account data, or target APKs are included in this repository.

## Signing key

`nav-overlays/nav-overlay.keystore` is a self-signed debug key used only to keep
the overlay package signatures stable across builds. It is not a security
control and must not be used for anything else.
