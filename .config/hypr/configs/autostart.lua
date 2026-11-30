-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function ()
    hl.exec_cmd("~/.config/hypr/scripts/launch-shell.sh")
    hl.exec_cmd("systemctl --user start wengine")
    hl.exec_cmd("kitty")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP DISPLAY")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP DISPLAY")
    hl.exec_cmd("~/.config/hypr/scripts/xdg-portal-hyprland.sh")
    hl.exec_cmd("/home/hime/remote-desktop/start.sh")
    hl.exec_cmd("blueman-applet")
end)
