#!/system/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
MARKER=/data/system/lepton_tv_nav_default.done
[ -e "$MARKER" ] && exit 0
log -t LeptonTvNav "applying default gesture navigation"
cmd overlay disable --user 0 com.android.internal.systemui.navbar.twobutton >/dev/null 2>&1
cmd overlay disable --user 0 com.android.internal.systemui.navbar.threebutton >/dev/null 2>&1
cmd overlay enable --user 0 com.android.internal.systemui.navbar.gestural >/dev/null 2>&1
settings put secure navigation_mode 2
touch "$MARKER"
