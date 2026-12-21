#!/usr/bin/env bash
# breeze-10-applets — builds installable zips into packages/.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

mkdir -p packages
rm -f packages/*.zip

shopt -s nullglob
for dir in org.kde.windowsmodern.*/; do
    dir=${dir%/}
    name=${dir#org.kde.windowsmodern.}
    version=$(python3 -c \
        'import json, sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Version"])' \
        "$dir/metadata.json")
    out="packages/breeze-10-applets-$name-$version.zip"
    echo "→ $out"
    zip -qr9 "$out" "$dir"
done
