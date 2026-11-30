#!/usr/bin/env bash
# Interactive and CLI Shell Switcher for Hyprland

MODE_FILE="$HOME/.config/hypr/shell-mode"
CURRENT_MODE=$(cat "$MODE_FILE" 2>/dev/null || echo "noctalia")

target="$1"

if [ -z "$target" ]; then
    # Interactive menu using Rofi with fallback
    ROFI_THEME="$HOME/.config/rofi/noctalia.rasi"
    if [ -f "$ROFI_THEME" ]; then
        CHOICE=$(printf "✨ Noctalia Shell (Modern blurred bottom bar & control center)\n⚡ Classic Dots (Waybar + Mako + Swaybg)" | rofi -dmenu -p "Select Shell" -theme "$ROFI_THEME" 2>/dev/null)
        status=$?
    else
        status=1
    fi

    # Fallback to default theme if custom theme had an error
    if [ $status -ne 0 ] && [ -z "$CHOICE" ]; then
        CHOICE=$(printf "✨ Noctalia Shell (Modern blurred bottom bar & control center)\n⚡ Classic Dots (Waybar + Mako + Swaybg)" | rofi -dmenu -p "Select Shell")
    fi

    if [[ "$CHOICE" == *"Noctalia"* ]]; then
        target="noctalia"
    elif [[ "$CHOICE" == *"Classic"* ]]; then
        target="classic"
    else
        exit 0
    fi
elif [ "$target" = "toggle" ]; then
    if [ "$CURRENT_MODE" = "noctalia" ]; then
        target="classic"
    else
        target="noctalia"
    fi
fi

echo "$target" > "$MODE_FILE"
"$HOME/.config/hypr/scripts/launch-shell.sh"

sleep 0.4
if command -v notify-send >/dev/null 2>&1; then
    if [ "$target" = "noctalia" ]; then
        notify-send "Desktop Shell" "Switched to Noctalia Shell" -i preferences-desktop-theme
    else
        notify-send "Desktop Shell" "Switched to Classic Dots (Waybar + Mako)" -i preferences-desktop-theme
    fi
fi
