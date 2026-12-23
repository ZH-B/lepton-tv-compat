#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Remove Armada's outdated prebuilt hwcomposer overrides from Lepton's
# derived tools so Valve's newer hwcomposer from the Lepton rootfs is used.
# Needed after an Armada OS / Steam Lepton update rebuilds the derived tool.
set -euo pipefail
base="${XDG_DATA_HOME:-$HOME/.local/share}"
for tool in "$base/lepton-armada/tool" "$base/lepton-tv/tool"; do
    ov="$tool/images/rootfs_overlay"
    [[ -d "$ov" ]] || continue
    rm -f -- "$ov/vendor/lib64/hw/hwcomposer.waydroid.so" \
             "$ov/vendor/lib64/libhwc2on1adapter.so"
    echo "fixed: $tool"
done
