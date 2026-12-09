#!/usr/bin/env bash
set -euo pipefail

PLUGIN_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_DIR="$PLUGIN_DIR/scripts"
TARGET_DIR="${HOME}/.local/bin"

MINIMIZE_SRC="$SOURCE_DIR/hypr-minimize.sh"
UNMINIMIZE_SRC="$SOURCE_DIR/hypr-unminimize.sh"
MINIMIZE_DST="$TARGET_DIR/hypr-minimize.sh"
UNMINIMIZE_DST="$TARGET_DIR/hypr-unminimize.sh"

printf '\nHypr Minimize Tray - guided setup\n'
printf '%s\n\n' 'This setup installs two scripts into ~/.local/bin.'
printf '%s\n' 'It does NOT edit your Hyprland configuration or create a keybinding.'
printf '%s\n\n' 'You will add your preferred shortcut manually using the README instructions.'

for command_name in hyprctl jq; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
        printf 'Missing dependency: %s\n' "$command_name" >&2
        if [[ "$command_name" == "jq" ]]; then
            printf 'Install jq with your distribution package manager, then run this installer again.\n' >&2
        else
            printf 'This plugin requires a running Hyprland installation with hyprctl available.\n' >&2
        fi
        exit 1
    fi
done

for source_file in "$MINIMIZE_SRC" "$UNMINIMIZE_SRC"; do
    if [[ ! -f "$source_file" ]]; then
        printf 'Required script not found: %s\n' "$source_file" >&2
        exit 1
    fi
done

mkdir -p "$TARGET_DIR"

existing=()
[[ -e "$MINIMIZE_DST" ]] && existing+=("$MINIMIZE_DST")
[[ -e "$UNMINIMIZE_DST" ]] && existing+=("$UNMINIMIZE_DST")

if ((${#existing[@]})); then
    printf 'The following files already exist:\n'
    printf '  %s\n' "${existing[@]}"
    read -r -p 'Replace these files? [y/N] ' answer
    case "$answer" in
        y|Y|yes|YES) ;;
        *) printf 'Setup cancelled. Existing files were not changed.\n'; exit 0 ;;
    esac
fi

install -Dm755 "$MINIMIZE_SRC" "$MINIMIZE_DST"
install -Dm755 "$UNMINIMIZE_SRC" "$UNMINIMIZE_DST"

printf '\nInstallation complete.\n'
printf '  Installed: %s\n' "$MINIMIZE_DST"
printf '  Installed: %s\n' "$UNMINIMIZE_DST"

case ":${PATH}:" in
    *":${TARGET_DIR}:"*) ;;
    *)
        printf '\nWARNING: %s is not currently in your PATH.\n' "$TARGET_DIR"
        printf 'The widget calls the restore script by its absolute path, but your keybind should too.\n'
        ;;
esac

printf '\nNext steps:\n'
printf '  1. Enable Hypr Minimize Tray in DMS Settings > Plugins.\n'
printf '  2. Add the widget to your DankBar layout.\n'
printf '  3. Add a keybind manually. See the README for the Lua example.\n'
printf '  4. Restart DMS if the widget does not appear: dms restart\n\n'
