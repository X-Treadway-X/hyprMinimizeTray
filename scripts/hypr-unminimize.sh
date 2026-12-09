#!/usr/bin/env bash
# Restore a minimized Hyprland window by address.
# Written for Hyprland 0.55+ (Lua config).
#
# HYPR_RESTORE_TO=current   (default): restore to the currently active workspace
# HYPR_RESTORE_TO=original: restore to the workspace it was minimized from

set -euo pipefail

# Validate the supplied window address before using it in a Lua expression.
ADDR="${1:?usage: hypr-unminimize.sh <window-address>}"

if [[ ! "$ADDR" =~ ^0x[[:xdigit:]]+$ ]]; then
    printf 'Invalid window address: %s\n' "$ADDR" >&2
    exit 1
fi

# Use the same private runtime directory as the minimize script.
: "${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}"

if [[ ! -d "$XDG_RUNTIME_DIR" || ! -w "$XDG_RUNTIME_DIR" ]]; then
    printf 'Invalid or inaccessible XDG_RUNTIME_DIR: %s\n' "$XDG_RUNTIME_DIR" >&2
    exit 1
fi

umask 077

STATE_FILE="$XDG_RUNTIME_DIR/hypr-minimized-state.json"
LOG="$XDG_RUNTIME_DIR/hypr-minimize.log"
RESTORE_TO="${HYPR_RESTORE_TO:-current}"

# Only allow the two documented restore modes.
if [[ "$RESTORE_TO" != "current" && "$RESTORE_TO" != "original" ]]; then
    printf 'Invalid HYPR_RESTORE_TO value: %s\n' "$RESTORE_TO" >&2
    exit 1
fi

# Validate integer values before inserting them into Lua expressions.
is_integer() {
    [[ "$1" =~ ^-?(0|[1-9][0-9]*)$ ]]
}

is_positive_integer() {
    [[ "$1" =~ ^[1-9][0-9]*$ ]]
}

run() {
    hyprctl dispatch "$1" >>"$LOG" 2>&1 || true
}

# Determine the workspace to restore to by default.
CURRENT_WS=$(hyprctl activeworkspace -j | jq -r '.id // empty')

if ! is_integer "$CURRENT_WS"; then
    printf 'Could not determine a valid current workspace ID.\n' >&2
    exit 1
fi

RESTORE_WS="$CURRENT_WS"
FLOATING=false
POS_X="" POS_Y="" SIZE_W="" SIZE_H=""

# Read saved window state, if available.
if [[ -f "$STATE_FILE" ]]; then
    STATE=$(jq -c --arg addr "$ADDR" '.[$addr] // empty' "$STATE_FILE")

    if [[ -n "$STATE" ]]; then
        FLOATING=$(jq -r '.floating // false' <<< "$STATE")

        # Accept only actual boolean values.
        if [[ "$FLOATING" != "true" && "$FLOATING" != "false" ]]; then
            FLOATING=false
        fi

        POS_X=$(jq -r '.x // empty' <<< "$STATE")
        POS_Y=$(jq -r '.y // empty' <<< "$STATE")
        SIZE_W=$(jq -r '.w // empty' <<< "$STATE")
        SIZE_H=$(jq -r '.h // empty' <<< "$STATE")

        # Restore the original workspace only if its ID is a valid integer.
        if [[ "$RESTORE_TO" == "original" ]]; then
            ORIG_WS=$(jq -r '.ws // empty' <<< "$STATE")

            if is_integer "$ORIG_WS"; then
                RESTORE_WS="$ORIG_WS"
            fi
        fi

        # Reject invalid coordinates.
        if ! is_integer "$POS_X" || ! is_integer "$POS_Y"; then
            POS_X="" POS_Y=""
        fi

        # Reject invalid window dimensions.
        if ! is_positive_integer "$SIZE_W" || ! is_positive_integer "$SIZE_H"; then
            SIZE_W="" SIZE_H=""
        fi
    fi

    # Remove the restored window's saved state.
    TMP=$(mktemp "$XDG_RUNTIME_DIR/hypr-minimized-state.XXXXXX")
    trap 'rm -f "$TMP"' EXIT

    jq --arg addr "$ADDR" 'del(.[$addr])' "$STATE_FILE" > "$TMP"
    mv "$TMP" "$STATE_FILE"

    trap - EXIT
fi

# Move the window to the selected workspace.
run "hl.dsp.window.move({ workspace = $RESTORE_WS, window = 'address:$ADDR' })"

# Restore floating window geometry when valid.
if [[ "$FLOATING" == "true" && -n "$POS_X" && -n "$POS_Y" ]]; then

    if [[ -n "$SIZE_W" && -n "$SIZE_H" ]]; then
        run "hl.dsp.window.resize({ x = $SIZE_W, y = $SIZE_H, window = 'address:$ADDR' })"
    fi

    # Restore position only if the saved coordinates are on the focused monitor.
    ON_SCREEN=$(hyprctl monitors -j | jq --argjson x "$POS_X" --argjson y "$POS_Y" \
        'map(select(.focused)) | .[0] | (.x <= $x and $x < (.x + .width) and .y <= $y and $y < (.y + .height))')

    if [[ "$ON_SCREEN" == "true" ]]; then
        run "hl.dsp.window.move({ x = $POS_X, y = $POS_Y, window = 'address:$ADDR' })"
    fi
fi

# Focus the restored window.
run "hl.dsp.focus({ window = 'address:$ADDR' })"
