#!/usr/bin/env bash
# breeze-10-applets — installs the source code into your session for development.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

dest="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids"

shopt -s nullglob
for src in org.kde.windowsmodern.*/; do
    name=${src%/}
    echo "→ $name"
    mkdir -p "$dest/$name"
    rsync -a --delete "$src" "$dest/$name/"
done

if systemctl --user cat plasma-plasmashell.service >/dev/null 2>&1; then
    systemctl --user restart plasma-plasmashell.service
else
    kquitapp6 plasmashell 2>/dev/null || true
    kstart plasmashell >/dev/null 2>&1 &
fi
echo "Done. Source code installed and plasmashell restarted."
