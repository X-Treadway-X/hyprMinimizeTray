# Hypr Minimize Tray

A DMS DankBar widget for Hyprland that mimics a traditional minimize-to-tray workflow.

Windows are moved to the `special:minimized` workspace. Their application icons appear dimmed in the DMS bar. Click an icon to restore its window.

## Features

- Minimizes the active window to `special:minimized`.
- Saves the original workspace, floating state, position, and size.
- Displays minimized windows as dimmed application icons in DankBar.
- Click an icon to restore that window.
- Supports horizontal and vertical bars.
- Works across monitors.
- Does not create, change, or remove keyboard shortcuts.

## Requirements

- Dux Modular Shell (DMS) 1.6.0 or newer.
- Hyprland 0.55+ using the Lua configuration interface.
- `hyprctl` (provided by Hyprland).
- `jq`.

Install `jq` using your distribution's package manager if it is missing.

## Install

### 1. Install the plugin through DMS

1. Open **DMS Settings → Plugins → Browse**.
2. Find **Hypr Minimized Windows (Bar)**.
3. Install it.
4. Enable it under **Settings → Plugins**.
5. Add the widget to your DankBar layout.

DMS installs the plugin repository under:

```text
~/.config/dms/plugins/hyprMinimizeTray/
```

### 2. Helper scripts

Both helper scripts are bundled with the plugin. No separate installation is required.

They are located in:

```text
~/.config/dms/plugins/hyprMinimizeTray/scripts/
├── hypr-minimize.sh
└── hypr-unminimize.sh
```

The scripts require `hyprctl` and `jq`, which must be available on your system.

### 3. Add your own keyboard shortcut

The plugin does **not** configure a keybind automatically. Choose a shortcut that does not conflict with your existing bindings.

For example, to use **Super + T**, add this to your Hyprland Lua configuration:

```lua
hl.bind("SUPER + T", hl.dsp.exec_cmd("~/.config/dms/plugins/hyprMinimizeTray/scripts/hypr-minimize.sh"))
```

You can replace `SUPER + T` with any available key combination. For example:

```lua
hl.bind("SUPER + M", hl.dsp.exec_cmd("~/.config/dms/plugins/hyprMinimizeTray/scripts/hypr-minimize.sh"))
```

Reload your Hyprland configuration using your normal configuration-reload method.

### 4. Restart DMS if needed

```bash
dms restart
```

## Usage

```text
Press your configured shortcut
         |
         v
Active window moves to special:minimized
         |
         v
Its dimmed icon appears in DankBar
         |
         v
Click the dimmed icon
         |
         v
Window is restored and focused
```

The default restore behaviour is to return the window to the currently active workspace.

To restore windows to the workspace they came from, set this environment variable for the restore script:

```bash
HYPR_RESTORE_TO=original
```

The default is:

```bash
HYPR_RESTORE_TO=current
```

## Uninstall

First disable/remove the widget through **DMS Settings → Plugins**.

The plugin's scripts are bundled inside its directory, so no separate helper-script uninstall is required.

If you previously used an older version that copied scripts into `~/.local/bin`, you can remove those old copies manually:

```bash
rm -i ~/.local/bin/hypr-minimize.sh ~/.local/bin/hypr-unminimize.sh
```

This does not touch your Hyprland configuration or keybindings.

After removing the plugin through DMS, its plugin directory can be removed by DMS. If you installed it manually from Git, remove that plugin directory yourself.

## Troubleshooting

### The widget does not appear

- Confirm the plugin is enabled in DMS Settings → Plugins.
- Confirm it has been added to the DankBar layout.
- Run `dms restart`.
- Check DMS logs for QML or plugin-loading errors.

### Clicking an icon does nothing

Check that the bundled restore script exists and is executable:

```bash
ls -l ~/.config/dms/plugins/hyprMinimizeTray/scripts/hypr-unminimize.sh
```

Check dependencies:

```bash
command -v hyprctl
command -v jq
```

Inspect the log:

```bash
cat "${XDG_RUNTIME_DIR:-/tmp}/hypr-minimize.log"
```

### The shortcut does nothing

Check that the keybind points to the bundled minimize script:

```lua
hl.bind("SUPER + T", hl.dsp.exec_cmd("~/.config/dms/plugins/hyprMinimizeTray/scripts/hypr-minimize.sh"))
```

Make sure you selected a key combination that is not already assigned.

## Project layout

```text
hyprMinimizeTray/
├── plugin.json
├── MinimizedTray.qml
├── README.md
├── LICENSE
├── REGISTRY_ENTRY.json
├── scripts/
│   ├── hypr-minimize.sh
│   └── hypr-unminimize.sh
└── install/
    ├── install.sh
    └── uninstall.sh
```

The `install/` scripts are legacy setup utilities. The current plugin does not require them.

## License

MIT. See [LICENSE](LICENSE).
