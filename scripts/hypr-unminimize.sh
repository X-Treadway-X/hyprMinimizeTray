#!/usr/bin/env bash
# Restore a minimized window by address (as printed by `hyprctl clients -j`).
# Written for Hyprland 0.55+ (Lua config).
#
# HYPR_RESTORE_TO=current   (default): restore to the currently active workspace
# HYPR_RESTORE_TO=original: restore to the workspace it was minimized from

set -euo pipefail

ADDR="${1:?usage: hypr-unminimize.sh <window-address>}"
STATE_FILE="/tmp/hypr-minimized-state.json"
LOG="${XDG_RUNTIME_DIR:-/tmp}/hypr-minimize.log"
RESTORE_TO="${HYPR_RESTORE_TO:-current}"

run() { hyprctl dispatch "$1" >>"$LOG" 2>&1 || true; }

CURRENT_WS=$(hyprctl activeworkspace -j | jq -r '.id')
RESTORE_WS="$CURRENT_WS"
FLOATING=false
POS_X="" POS_Y="" SIZE_W="" SIZE_H=""

if [[ -f "$STATE_FILE" ]]; then
    STATE=$(jq -r --arg addr "$ADDR" '.[$addr] // empty' "$STATE_FILE")
    if [[ -n "$STATE" ]]; then
        FLOATING=$(echo "$STATE" | jq -r '.floating // false')
        POS_X=$(echo "$STATE" | jq -r '.x // empty')
        POS_Y=$(echo "$STATE" | jq -r '.y // empty')
        SIZE_W=$(echo "$STATE" | jq -r '.w // empty')
        SIZE_H=$(echo "$STATE" | jq -r '.h // empty')
        if [[ "$RESTORE_TO" == "original" ]]; then
            ORIG_WS=$(echo "$STATE" | jq -r '.ws // empty')
            [[ -n "$ORIG_WS" ]] && RESTORE_WS="$ORIG_WS"
        fi
    fi
    TMP=$(mktemp)
    trap 'rm -f "$TMP"' EXIT
    jq --arg addr "$ADDR" 'del(.[$addr])' "$STATE_FILE" > "$TMP" && mv "$TMP" "$STATE_FILE"
    trap - EXIT
fi

run "hl.dsp.window.move({ workspace = $RESTORE_WS, window = 'address:$ADDR' })"

# Floating windows: restore size, and position if it still lands on the focused monitor.
if [[ "$FLOATING" == "true" && -n "$POS_X" && -n "$POS_Y" ]]; then
    if [[ -n "$SIZE_W" && -n "$SIZE_H" ]]; then
        run "hl.dsp.window.resize({ x = $SIZE_W, y = $SIZE_H, window = 'address:$ADDR' })"
    fi
    ON_SCREEN=$(hyprctl monitors -j | jq --argjson x "$POS_X" --argjson y "$POS_Y" \
        'map(select(.focused)) | .[0] | (.x <= $x and $x < (.x + .width) and .y <= $y and $y < (.y + .height))')
    if [[ "$ON_SCREEN" == "true" ]]; then
        run "hl.dsp.window.move({ x = $POS_X, y = $POS_Y, window = 'address:$ADDR' })"
    fi
fi

run "hl.dsp.focus({ window = 'address:$ADDR' })"
