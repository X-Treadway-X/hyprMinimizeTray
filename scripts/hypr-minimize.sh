#!/usr/bin/env bash
# Minimize the active Hyprland window to the special:minimized workspace.
# Saves workspace, floating state, position and size so unminimize can restore them.
# Written for Hyprland 0.55+ Lua config: dispatch takes a Lua expression string.

set -euo pipefail

STATE_FILE="/tmp/hypr-minimized-state.json"
LOG="${XDG_RUNTIME_DIR:-/tmp}/hypr-minimize.log"

ACTIVE_JSON=$(hyprctl activewindow -j)
ADDR=$(echo "$ACTIVE_JSON" | jq -r '.address // empty')

# Nothing focused, or already minimized: do nothing.
if [[ -z "$ADDR" || "$ADDR" == "null" ]]; then
    exit 0
fi
if [[ "$(echo "$ACTIVE_JSON" | jq -r '.workspace.name')" == "special:minimized" ]]; then
    exit 0
fi

WS_ID=$(echo "$ACTIVE_JSON" | jq -r '.workspace.id')
FLOATING=$(echo "$ACTIVE_JSON" | jq -r '.floating')
POS_X=$(echo "$ACTIVE_JSON" | jq -r '.at[0]')
POS_Y=$(echo "$ACTIVE_JSON" | jq -r '.at[1]')
SIZE_W=$(echo "$ACTIVE_JSON" | jq -r '.size[0]')
SIZE_H=$(echo "$ACTIVE_JSON" | jq -r '.size[1]')

[[ -f "$STATE_FILE" ]] || echo '{}' > "$STATE_FILE"

TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT
jq --arg addr "$ADDR" --argjson ws "$WS_ID" \
    --argjson floating "$FLOATING" \
    --argjson x "$POS_X" --argjson y "$POS_Y" \
    --argjson w "$SIZE_W" --argjson h "$SIZE_H" \
    '.[$addr] = {"ws": $ws, "floating": $floating, "x": $x, "y": $y, "w": $w, "h": $h}' \
    "$STATE_FILE" > "$TMP"
mv "$TMP" "$STATE_FILE"
trap - EXIT

# follow = false keeps you on the current workspace instead of jumping to the special one.
hyprctl dispatch "hl.dsp.window.move({ workspace = 'special:minimized', window = 'address:$ADDR', follow = false })" >>"$LOG" 2>&1
