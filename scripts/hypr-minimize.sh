#!/usr/bin/env bash
# Minimize the active Hyprland window to the special:minimized workspace.
# Saves workspace, floating state, position and size so unminimize can restore them.
# Written for Hyprland 0.55+ Lua config: dispatch takes a Lua expression string.

set -euo pipefail

# Store runtime state in the private user runtime directory.
: "${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}"

if [[ ! -d "$XDG_RUNTIME_DIR" || ! -w "$XDG_RUNTIME_DIR" ]]; then
    printf 'Invalid or inaccessible XDG_RUNTIME_DIR: %s\n' "$XDG_RUNTIME_DIR" >&2
    exit 1
fi

# Restrict newly created files to the current user.
umask 077

STATE_FILE="$XDG_RUNTIME_DIR/hypr-minimized-state.json"
LOG="$XDG_RUNTIME_DIR/hypr-minimize.log"

ACTIVE_JSON=$(hyprctl activewindow -j)
ADDR=$(echo "$ACTIVE_JSON" | jq -r '.address // empty')

# Nothing focused, or already minimized: do nothing.
if [[ -z "$ADDR" || "$ADDR" == "null" ]]; then
    exit 0
fi

# Only accept valid hexadecimal Hyprland window addresses.
if [[ ! "$ADDR" =~ ^0x[[:xdigit:]]+$ ]]; then
    printf 'Invalid window address: %s\n' "$ADDR" >&2
    exit 1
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

# Validate integer values before saving them for later Lua expressions.
is_integer() {
    [[ "$1" =~ ^-?(0|[1-9][0-9]*)$ ]]
}

is_positive_integer() {
    [[ "$1" =~ ^[1-9][0-9]*$ ]]
}

if ! is_integer "$WS_ID"; then
    printf 'Invalid workspace ID: %s\n' "$WS_ID" >&2
    exit 1
fi

if [[ "$FLOATING" != "true" && "$FLOATING" != "false" ]]; then
    printf 'Invalid floating state: %s\n' "$FLOATING" >&2
    exit 1
fi

if ! is_integer "$POS_X" || ! is_integer "$POS_Y"; then
    printf 'Invalid window position: x=%s, y=%s\n' "$POS_X" "$POS_Y" >&2
    exit 1
fi

if ! is_positive_integer "$SIZE_W" || ! is_positive_integer "$SIZE_H"; then
    printf 'Invalid window size: width=%s, height=%s\n' "$SIZE_W" "$SIZE_H" >&2
    exit 1
fi

[[ -f "$STATE_FILE" ]] || echo '{}' > "$STATE_FILE"

TMP=$(mktemp "$XDG_RUNTIME_DIR/hypr-minimized-state.XXXXXX")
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
