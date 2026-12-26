#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
THEME_NAME="breeze-custom"
SOURCE_DIR="$SCRIPT_DIR/theme"
ICONS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
DEST_DIR="$ICONS_DIR/$THEME_NAME"
CACHE_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/icon-cache.kcache"
APPLY=1

usage() {
    cat <<'EOF'
Usage: ./install.sh [--no-apply]

Installs the Breeze Custom icon theme into
${XDG_DATA_HOME:-$HOME/.local/share}/icons/breeze-custom, clears KDE's icon
cache and applies the theme with plasma-changeicons.

Options:
  --no-apply   Install and clear the cache without changing the active theme
  -h, --help   Show this help
EOF
}

for arg in "$@"; do
    case "$arg" in
        --no-apply) APPLY=0 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; usage >&2; exit 2 ;;
    esac
done

if [ ! -f "$SOURCE_DIR/index.theme" ]; then
    echo "Theme source not found at $SOURCE_DIR. Run 'python3 build.py' first." >&2
    exit 1
fi

mkdir -p "$ICONS_DIR"
rm -rf "$DEST_DIR"
cp -a "$SOURCE_DIR" "$DEST_DIR"
echo "Installed $THEME_NAME -> $DEST_DIR"

rm -f "$CACHE_FILE"

if [ "$APPLY" -eq 0 ]; then
    echo "Icon cache cleared. Theme not applied (--no-apply)."
    exit 0
fi

CHANGER=""
for candidate in \
    /usr/libexec/plasma-changeicons \
    /usr/lib/plasma-changeicons \
    /usr/lib/x86_64-linux-gnu/libexec/plasma-changeicons; do
    if [ -x "$candidate" ]; then
        CHANGER="$candidate"
        break
    fi
done
if [ -z "$CHANGER" ] && command -v plasma-changeicons >/dev/null 2>&1; then
    CHANGER="$(command -v plasma-changeicons)"
fi

if [ -n "$CHANGER" ]; then
    # Toggle away and back so running apps reconfigure even if the theme was
    # already active. Never pass --help: any argument is treated as a theme name.
    "$CHANGER" breeze || true
    "$CHANGER" breeze-custom
elif command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group Icons --key Theme "$THEME_NAME"
else
    echo "No KDE icon-theme helper found." >&2
    echo "Select 'Breeze Custom' in System Settings > Colors & Themes > Icons." >&2
    exit 1
fi

if command -v kbuildsycoca6 >/dev/null 2>&1; then
    kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
fi

echo "Applied $THEME_NAME. If icons do not refresh, run:"
echo "  systemctl --user restart plasma-plasmashell.service"
