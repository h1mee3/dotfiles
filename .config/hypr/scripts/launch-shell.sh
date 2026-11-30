#!/usr/bin/env bash
# Managed Desktop Shell Launcher for Hyprland
# Supports switching between Noctalia and Classic Dots

MODE_FILE="$HOME/.config/hypr/shell-mode"
MODE=$(cat "$MODE_FILE" 2>/dev/null || echo "noctalia")

export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"

if [ "$MODE" = "noctalia" ]; then
    # Stop classic shell components and notifications
    systemctl --user stop mako.service 2>/dev/null || true
    killall -q waybar mako swaybg nwg-dock-hyprland 2>/dev/null || true

    # Start Noctalia Solaar bridge daemon
    systemctl --user start noctalia-solaar-bridge.service 2>/dev/null || true

    # Start Noctalia daemon if not running
    if ! pgrep -x "noctalia" >/dev/null 2>&1; then
        noctalia -d >/dev/null 2>&1
    fi

    # Start Pacman workspaces sync daemon
    systemctl --user start hypr-pacman-workspaces.service 2>/dev/null || true
else
    # Stop Noctalia shell and daemons
    killall -q noctalia 2>/dev/null || true
    systemctl --user stop noctalia-solaar-bridge.service 2>/dev/null || true
    systemctl --user stop hypr-pacman-workspaces.service 2>/dev/null || true


    # Start classic components
    if ! pgrep -x "swaybg" >/dev/null 2>&1; then
        nohup swaybg -i "$HOME/.config/hypr/wallpapers/kanagawa.png" -m fill >/dev/null 2>&1 &
    fi
    if ! pgrep -x "waybar" >/dev/null 2>&1; then
        nohup waybar >/dev/null 2>&1 &
    fi
    if ! pgrep -x "mako" >/dev/null 2>&1; then
        systemctl --user start mako.service 2>/dev/null || nohup mako >/dev/null 2>&1 &
    fi
    if command -v nwg-dock-hyprland >/dev/null 2>&1; then
        if ! pgrep -f "nwg-dock-hyprland" >/dev/null 2>&1; then
            nohup nwg-dock-hyprland -i 32 -mb 10 -p bottom -c "rofi -show drun" -a center -d -hd 20 >/dev/null 2>&1 &
        fi
    fi
fi
