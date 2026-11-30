---------------------
---- KEYBINDINGS ----
---------------------

-- See https://wiki.hypr.land/Configuring/Basics/Binds/ for more
local mod = "ALT"

-- Applications and utilities
hl.bind(mod .. " + Return",    hl.dsp.exec_cmd("kitty"))
hl.bind(mod .. " + SHIFT + A", hl.dsp.exec_cmd("ani-cli --rofi"))
hl.bind(mod .. " + SHIFT + Y", hl.dsp.exec_cmd("~/.config/hypr/scripts/youtube.sh"))
hl.bind(mod .. " + Q",         hl.dsp.window.close())
hl.bind(mod .. " + F",         hl.dsp.window.fullscreen())
--hl.bind(mod .. " + M",         hl.dsp.exec_cmd("wlogout"))
hl.bind(mod .. " + E",         hl.dsp.exec_cmd("nautilus"))
hl.bind(mod .. " + V",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + W",         hl.dsp.exec_cmd("rofi -show drun"))
hl.bind(mod .. " + P",         hl.dsp.exec_cmd("~/.config/hypr/scripts/display-manager.sh"))
hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd("rofi -show run"))
hl.bind(mod .. " + SHIFT + D", hl.dsp.exec_cmd("vesktop"))
hl.bind(mod .. " + SHIFT + X", hl.dsp.exec_cmd("brave"))
hl.bind(mod .. " + Z",         hl.dsp.exec_cmd("cliphist list | wofi --dmenu | cliphist decode | wl-copy"))
hl.bind(mod .. " + N",         hl.dsp.exec_cmd("~/.config/eww/scripts/toggle_sidebar.sh"))
-- Shell Switcher: Fast toggle between Noctalia and Classic Waybar
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("/home/hime/.config/hypr/scripts/switch-shell.sh toggle"))

-- Screenshots
hl.bind("SUPER + SHIFT + S",   hl.dsp.exec_cmd("/home/hime/.config/hypr/scripts/screenshot.sh"))
hl.bind("Print",               hl.dsp.exec_cmd("/home/hime/.config/hypr/scripts/screenshot.sh"))

-- Shell Switcher (Noctalia vs Classic Dots)
hl.bind(mod .. " + F12",       hl.dsp.exec_cmd("/home/hime/.config/hypr/scripts/switch-shell.sh"))
hl.bind("SUPER + F12",         hl.dsp.exec_cmd("/home/hime/.config/hypr/scripts/switch-shell.sh"))

-- Noctalia Controls
hl.bind(mod .. " + S",         hl.dsp.exec_cmd("noctalia msg panel-toggle control-center"))
hl.bind(mod .. " + space",     hl.dsp.exec_cmd("noctalia msg panel-toggle launcher"))
hl.bind(mod .. " + comma",     hl.dsp.exec_cmd("noctalia msg settings-toggle"))
hl.bind("SUPER + Tab",         hl.dsp.exec_cmd("noctalia msg window-switcher"))

-- Move focus with mod + arrow keys
hl.bind(mod .. " + left",      hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right",     hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",        hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",      hl.dsp.focus({ direction = "down" }))

-- Cycle through windows with mod + SHIFT + arrow keys
hl.bind(mod .. " + SHIFT + left",  hl.dsp.exec_cmd("~/.config/hypr/scripts/cycle_windows.sh prev"))
hl.bind(mod .. " + SHIFT + right", hl.dsp.exec_cmd("~/.config/hypr/scripts/cycle_windows.sh"))
hl.bind(mod .. " + SHIFT + up",    hl.dsp.exec_cmd("~/.config/hypr/scripts/cycle_windows.sh prev"))
hl.bind(mod .. " + SHIFT + down",  hl.dsp.exec_cmd("~/.config/hypr/scripts/cycle_windows.sh"))

-- Switch workspaces with mod + [0-9]
-- Move active window to a workspace with mod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scroll through existing workspaces with mod + scroll
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mod + LMB/RMB and dragging
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Media player controls (requires playerctl)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
