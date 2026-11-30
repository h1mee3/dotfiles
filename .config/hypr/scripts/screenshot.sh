#!/usr/bin/env bash
# Area Screenshot script for Hyprland
# Copies selected area to clipboard and saves a copy in ~/Pictures/Screenshots

DIR="$HOME/Pictures/Screenshots"
mkdir -p "$DIR"
FILE="$DIR/screenshot_$(date +'%Y-%m-%d_%H-%M-%S').png"

case "$1" in
    -f|--full|full)
        grim "$FILE"
        ;;
    -w|--window|window)
        GEOM=$(hyprctl activewindow -j 2>/dev/null | jq -r 'if .at and .size then "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])" else empty end' 2>/dev/null)
        if [ -n "$GEOM" ]; then
            grim -g "$GEOM" "$FILE"
        fi
        ;;
    *)
        GEOM=$(slurp 2>/dev/null)
        if [ -n "$GEOM" ]; then
            grim -g "$GEOM" "$FILE"
        fi
        ;;
esac

if [ -f "$FILE" ]; then
    wl-copy --type image/png < "$FILE"
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -a "Screenshot" "Screenshot Copied" "Saved to Pictures/Screenshots and copied to clipboard" -i camera-photo
    fi
fi
