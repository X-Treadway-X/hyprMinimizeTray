
#!/usr/bin/env bash
set -euo pipefail

PLUGIN_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT_DIR="$PLUGIN_DIR/scripts"

MINIMIZE_SCRIPT="$SCRIPT_DIR/hypr-minimize.sh"
UNMINIMIZE_SCRIPT="$SCRIPT_DIR/hypr-unminimize.sh"

printf '\nHypr Minimize Tray - setup check\n\n'

# Check required dependencies.
for command_name in hyprctl jq; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
        printf 'Missing dependency: %s\n' "$command_name" >&2

        if [[ "$command_name" == "jq" ]]; then
            printf 'Install jq using your distribution package manager.\n' >&2
        else
            printf 'Make sure Hyprland is installed and hyprctl is available.\n' >&2
        fi

        exit 1
    fi

    printf 'Found dependency: %s\n' "$command_name"
done

printf '\n'

# Verify that both bundled scripts exist and are executable.
for script in "$MINIMIZE_SCRIPT" "$UNMINIMIZE_SCRIPT"; do
    if [[ ! -f "$script" ]]; then
        printf 'Missing script: %s\n' "$script" >&2
        exit 1
    fi

    if [[ ! -x "$script" ]]; then
        printf 'Script is not executable: %s\n' "$script" >&2
        printf 'Run: chmod +x "%s"\n' "$script" >&2
        exit 1
    fi

    printf 'Found executable: %s\n' "$script"
done

printf '\nSetup check completed successfully.\n'
printf 'No files were copied or modified.\n\n'

printf 'Bundled scripts:\n'
printf '  Minimize:   %s\n' "$MINIMIZE_SCRIPT"
printf '  Restore:    %s\n\n' "$UNMINIMIZE_SCRIPT"

printf 'Configure your Hyprland keybind using the minimize script.\n'
printf 'See the README for an example.\n\n'

printf 'Enable the plugin in DMS Settings > Plugins and add it to DankBar.\n'
printf 'Restart DMS if needed: dms restart\n\n'
