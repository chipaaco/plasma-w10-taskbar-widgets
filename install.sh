#!/usr/bin/env bash
# breeze-10-applets — installs the packaged applets into Plasma 6.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

restart_shell() {
    if systemctl --user cat plasma-plasmashell.service >/dev/null 2>&1; then
        systemctl --user restart plasma-plasmashell.service
    else
        kquitapp6 plasmashell 2>/dev/null || true
        kstart plasmashell >/dev/null 2>&1 &
    fi
}

shopt -s nullglob
zips=(packages/*.zip)
if [ ${#zips[@]} -eq 0 ]; then
    mkdir -p packages
    for dir in org.kde.windowsmodern.*/; do
        dir=${dir%/}
        name=${dir#org.kde.windowsmodern.}
        version=$(python3 -c \
            'import json, sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Version"])' \
            "$dir/metadata.json")
        zip -qr9 "packages/breeze-10-applets-$name-$version.zip" "$dir"
    done
    zips=(packages/*.zip)
fi
if [ ${#zips[@]} -eq 0 ]; then
    echo "No applets found." >&2
    exit 1
fi

for zip in "${zips[@]}"; do
    meta=$(unzip -Z1 "$zip" | grep -E '(^|/)metadata\.json$' | head -n1)
    id=$(unzip -p "$zip" "$meta" | python3 -c \
        'import json, sys; print(json.load(sys.stdin)["KPlugin"]["Id"])')
    echo "→ $id"
    if kpackagetool6 -t Plasma/Applet -l | grep -qxF "$id"; then
        kpackagetool6 -t Plasma/Applet -u "$zip"
    else
        kpackagetool6 -t Plasma/Applet -i "$zip"
    fi
done

restart_shell
echo "Done. Find the applets in Add Widgets."
