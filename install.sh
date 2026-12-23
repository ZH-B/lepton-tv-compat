#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Install the Lepton (Android TV) compatibility tool into the user's Steam
# compatibilitytools.d directory. Must be run as the desktop user, not root.
set -euo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
src="${here}/lepton-tv"
steam_root="${HOME}/.local/share/Steam"
compat_dir="${steam_root}/compatibilitytools.d"
dest="${compat_dir}/lepton-tv"

if [[ ! -d "${src}" ]]; then
    echo "lepton-tv source directory not found: ${src}" >&2
    exit 1
fi
if [[ ! -d "${steam_root}/steamapps" ]]; then
    echo "Steam directory not found: ${steam_root}" >&2
    echo "Run this script as the desktop user on Armada OS, after starting Steam once." >&2
    exit 1
fi

mkdir -p -- "${compat_dir}"
if [[ -e "${dest}" || -L "${dest}" ]]; then
    backup="${dest}.bak-$(date +%Y%m%d-%H%M%S)"
    if [[ -e "${backup}" || -L "${backup}" ]]; then
        backup="${backup}-$$"
    fi
    mv -- "${dest}" "${backup}"
    echo "Moved existing installation to ${backup}"
fi

cp -a -- "${src}" "${dest}"
chmod 755 -- "${dest}/lepton" "${dest}/overlay/vendor/bin/lepton_tv_nav_default.sh"

armada_ok=0
for dir in \
    /usr/share/steam/compatibilitytools.d/lepton-armada \
    "${steam_root}/compatibilitytools.d/lepton-armada" \
    "${HOME}/.steam/root/compatibilitytools.d/lepton-armada"; do
    if [[ -f "${dir}/liblepton.sh" && -d "${dir}/overlay" ]]; then
        armada_ok=1
        break
    fi
done
if (( armada_ok == 0 )); then
    echo "Warning: Armada's lepton-armada compatibility tool was not found." >&2
    echo "The TV tool needs its liblepton.sh and overlay; install Armada's Lepton" >&2
    echo "compatibility layer before launching the target APK." >&2
fi

cat <<EOF
Installed to: ${dest}

Next steps:
  1. Restart Steam so it rescans compatibilitytools.d.
  2. Add your TV APK as a non-Steam game.
  3. Properties -> Compatibility -> Force a specific tool -> "Lepton (Android TV)".
  4. Launch it from Game Mode.
EOF
