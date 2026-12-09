#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="${HOME}/.local/bin"
FILES=(
    "$TARGET_DIR/hypr-minimize.sh"
    "$TARGET_DIR/hypr-unminimize.sh"
)

printf '\nHypr Minimize Tray - script removal\n'
printf 'This removes only the two scripts installed in %s.\n' "$TARGET_DIR"
printf 'It does NOT edit your Hyprland configuration or remove the DMS plugin directory.\n\n'

found=()
for file in "${FILES[@]}"; do
    [[ -e "$file" ]] && found+=("$file")
done

if ((${#found[@]} == 0)); then
    printf 'No installed Hypr Minimize Tray scripts were found.\n'
    exit 0
fi

printf 'The following files will be removed:\n'
printf '  %s\n' "${found[@]}"
read -r -p 'Continue? [y/N] ' answer
case "$answer" in
    y|Y|yes|YES) ;;
    *) printf 'Cancelled. No files were removed.\n'; exit 0 ;;
esac

rm -f -- "${found[@]}"
printf '\nRemoved the installed scripts.\n'
printf 'To remove the widget itself, uninstall/disable it through DMS Settings > Plugins.\n'
