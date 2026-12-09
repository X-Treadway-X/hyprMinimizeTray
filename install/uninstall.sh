
#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="${HOME}/.local/bin"

FILES=(
    "$TARGET_DIR/hypr-minimize.sh"
    "$TARGET_DIR/hypr-unminimize.sh"
)

printf '\nHypr Minimize Tray - legacy script cleanup\n\n'
printf 'This removes old helper-script copies from:\n'
printf '  %s\n\n' "$TARGET_DIR"

printf 'The bundled plugin scripts will NOT be affected.\n'
printf 'Your Hyprland configuration and keybindings will NOT be changed.\n\n'

found=()

for file in "${FILES[@]}"; do
    [[ -f "$file" ]] && found+=("$file")
done

if ((${#found[@]} == 0)); then
    printf 'No legacy helper scripts were found. Nothing to remove.\n'
    exit 0
fi

printf 'The following legacy files will be removed:\n'
printf '  %s\n' "${found[@]}"

read -r -p 'Continue? [y/N] ' answer

case "$answer" in
    y|Y|yes|YES) ;;
    *)
        printf 'Cancelled. No files were removed.\n'
        exit 0
        ;;
esac

rm -f -- "${found[@]}"

printf '\nLegacy helper scripts removed successfully.\n'
printf 'The bundled scripts remain inside the plugin directory.\n\n'
