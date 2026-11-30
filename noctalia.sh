#!/usr/bin/env bash
set -euo pipefail

BACKUP_SUFFIX="$(date +%Y%m%d_%H%M%S).bak"

# ----------------------------------------------------------------------
# Directories & Files
# ----------------------------------------------------------------------
HYPR_DIR="$HOME/.config/hypr"
THEMES_DIR="$HYPR_DIR/themes"
WAYBAR_DIR="$HOME/.config/waybar"
KITTY_DIR="$HOME/.config/kitty"
ROFI_DIR="$HOME/.config/rofi"
MAKO_DIR="$HOME/.config/mako"
GTK3_DIR="$HOME/.config/gtk-3.0"
GTK4_DIR="$HOME/.config/gtk-4.0"
ICONS_DIR="$HOME/.icons/default"
EWW_DIR="$HOME/.config/eww"

HYPR_CONF="$HYPR_DIR/hyprland.conf"
HYPRLOCK_CONF="$HYPR_DIR/hyprlock.conf"
WAYBAR_STYLE="$WAYBAR_DIR/style.css"
KITTY_CONF="$KITTY_DIR/kitty.conf"
ROFI_CONF="$ROFI_DIR/config.rasi"
MAKO_CONF="$MAKO_DIR/config"
GTK3_CSS="$GTK3_DIR/gtk.css"
GTK3_SETTINGS="$GTK3_DIR/settings.ini"
GTK4_CSS="$GTK4_DIR/gtk.css"
INDEX_THEME="$ICONS_DIR/index.theme"
EWW_YUCK="$EWW_DIR/eww.yuck"
EWW_SCSS="$EWW_DIR/eww.scss"

CURSOR_THEME="Bibata-Modern-Ice"
CURSOR_SIZE=24

mkdir -p "$THEMES_DIR" "$WAYBAR_DIR" "$KITTY_DIR" "$ROFI_DIR" "$MAKO_DIR" "$GTK3_DIR" "$GTK4_DIR" "$ICONS_DIR" "$EWW_DIR"

backup_file() {
    local file="$1"
    if [ -f "$file" ]; then
        cp "$file" "$file.$BACKUP_SUFFIX"
    fi
}

# ----------------------------------------------------------------------
# 1. Hyprland Configuration
# ----------------------------------------------------------------------
echo "==> [Hyprland] Writing theme and cursor configuration..."
cat << EOF > "$THEMES_DIR/noctalia.conf"
# Noctalia Palette & Visuals
\$bg_dark          = rgb(0b0c15)
\$bg_surface       = rgb(141526)
\$bg_elevated      = rgb(1e2038)
\$fg_primary       = rgb(e0e2f5)
\$fg_muted         = rgb(7a7f9d)

# Accents
\$noctalia_cyan    = rgb(48d0e0)
\$noctalia_violet  = rgb(8a5cf6)
\$noctalia_rose    = rgb(ec4899)
\$noctalia_amber   = rgb(f59e0b)

# Cursor environment variables
env = XCURSOR_THEME,$CURSOR_THEME
env = XCURSOR_SIZE,$CURSOR_SIZE
env = HYPRCURSOR_THEME,$CURSOR_THEME
env = HYPRCURSOR_SIZE,$CURSOR_SIZE

# Auto-spawn Eww desktop widgets on startup
exec-once = eww daemon && eww open desktop_card

general {
    gaps_in = 4
    gaps_out = 8
    border_size = 2
    col.active_border = \$noctalia_violet \$noctalia_cyan 45deg
    col.inactive_border = \$bg_elevated
    layout = dwindle
    resize_on_border = true
}

decoration {
    rounding = 10
    active_opacity = 0.96
    inactive_opacity = 0.88

    shadow {
        enabled = true
        range = 20
        render_power = 3
        color = rgba(0b0c15cc)
        color_inactive = rgba(0b0c1566)
    }

    blur {
        enabled = true
        size = 6
        passes = 3
        new_optimizations = true
        ignore_opacity = true
        xray = false
        noise = 0.02
        contrast = 1.1
        brightness = 0.95
    }
}

group {
    col.border_active = \$noctalia_cyan
    col.border_inactive = \$bg_surface

    groupbar {
        font_family = "JetBrainsMono Nerd Font"
        font_size = 10
        gradients = true
        col.active = \$noctalia_violet
        col.inactive = \$bg_surface
        text_color = \$fg_primary
    }
}
EOF

ln -sf "$THEMES_DIR/noctalia.conf" "$THEMES_DIR/current.conf"

if [ -f "$HYPR_CONF" ]; then
    if ! grep -q "themes/current.conf" "$HYPR_CONF" && ! grep -q "themes/noctalia.conf" "$HYPR_CONF"; then
        backup_file "$HYPR_CONF"
        sed -i '1i# Active Theme\nsource = ~/.config/hypr/themes/current.conf\n' "$HYPR_CONF"
        echo "==> [Hyprland] Sourced current.conf in hyprland.conf"
    fi
else
    echo "source = ~/.config/hypr/themes/current.conf" > "$HYPR_CONF"
fi

# ----------------------------------------------------------------------
# 2. Eww Desktop Widget (Clock, Date & Hardware Stats)
# ----------------------------------------------------------------------
echo "==> [Eww] Writing desktop widget configuration..."
backup_file "$EWW_YUCK"
backup_file "$EWW_SCSS"

cat << 'EOF' > "$EWW_YUCK"
;; Pollers for Time, Date, and Hardware Stats
(defpoll time :interval "1s" "date '+%H:%M'")
(defpoll date :interval "1m" "date '+%A, %B %d'")
(defpoll cpu  :interval "2s" "grep 'cpu ' /proc/stat | awk '{print int(($2+$4)*100/($2+$4+$5))}'")
(defpoll ram  :interval "2s" "free -m | awk '/Mem:/ {print int($3/$2*100)}'")

(defwidget stat_bar [icon value classname]
  (box :class "stat-row" :orientation "h" :space-evenly false :spacing 12
    (label :class "stat-icon" :text icon)
    (scale :class "stat-bar ${classname}" :min 0 :max 101 :value value :active false)
    (label :class "stat-pct" :text "${value}%")))

(defwidget desktop_card_widget []
  (box :class "noctalia-card" :orientation "v" :space-evenly false :spacing 14
    (box :class "clock-section" :orientation "v" :space-evenly false
      (label :class "clock-label" :text time)
      (label :class "date-label" :text date))
    (box :class "card-divider")
    (box :class "stats-section" :orientation "v" :space-evenly false :spacing 10
      (stat_bar :icon "󰻠" :value cpu :classname "cpu-bar")
      (stat_bar :icon "󰍛" :value ram :classname "ram-bar"))))

(defwindow desktop_card
  :monitor 0
  :geometry (geometry :x "42px"
                      :y "60px"
                      :width "310px"
                      :anchor "top left")
  :stacking "bottom"
  :exclusive false
  :focusable false
  (desktop_card_widget))
EOF

cat << 'EOF' > "$EWW_SCSS"
$bg-card:       rgba(11, 12, 21, 0.72);
$bg-surface:    #141526;
$bg-elevated:   #1e2038;
$fg-main:       #e0e2f5;
$fg-muted:      #7a7f9d;
$cyan:          #48d0e0;
$violet:        #8a5cf6;
$rose:          #ec4899;

* {
  all: unset;
  font-family: "JetBrainsMono Nerd Font", sans-serif;
}

.noctalia-card {
  background-color: $bg-card;
  border: 1.5px solid rgba(138, 92, 246, 0.4);
  border-radius: 14px;
  padding: 20px;
  box-shadow: 0 10px 25px rgba(0, 0, 0, 0.5);
}

.clock-label {
  font-size: 46px;
  font-weight: 800;
  color: $fg-main;
}

.date-label {
  font-size: 13px;
  font-weight: 500;
  color: $fg-muted;
  margin-top: -4px;
}

.card-divider {
  min-height: 1px;
  background-color: $bg-elevated;
  margin: 4px 0;
}

.stat-row {
  margin: 2px 0;
}

.stat-icon {
  font-size: 16px;
  color: $cyan;
  min-width: 20px;
}

.stat-pct {
  font-size: 12px;
  font-weight: 600;
  color: $fg-muted;
  min-width: 38px;
  text-align: right;
}

scale.stat-bar trough {
  background-color: $bg-surface;
  border: 1px solid $bg-elevated;
  border-radius: 6px;
  min-height: 8px;
  min-width: 160px;
}

scale.stat-bar highlight {
  border-radius: 6px;
}

scale.cpu-bar highlight {
  background: linear-gradient(90deg, $violet, $cyan);
}

scale.ram-bar highlight {
  background: linear-gradient(90deg, $cyan, $rose);
}
EOF

# ----------------------------------------------------------------------
# 3. Hyprlock Configuration
# ----------------------------------------------------------------------
echo "==> [Hyprlock] Writing lockscreen configuration..."
backup_file "$HYPRLOCK_CONF"

cat << 'EOF' > "$HYPRLOCK_CONF"
background {
    monitor =
    path = screenshot
    blur_passes = 3
    blur_size = 8
    noise = 0.02
    contrast = 0.95
    brightness = 0.65
    color = rgba(11, 12, 21, 1.0)
}

label {
    monitor =
    text = $TIME
    color = rgb(224, 226, 245)
    font_size = 72
    font_family = JetBrainsMono Nerd Font Bold
    position = 0, 180
    halign = center
    valign = center
    shadow_passes = 2
    shadow_size = 4
    shadow_color = rgba(11, 12, 21, 0.8)
}

label {
    monitor =
    text = cmd[update:1000] echo "$(date +"%A, %B %d")"
    color = rgb(122, 127, 157)
    font_size = 18
    font_family = JetBrainsMono Nerd Font
    position = 0, 100
    halign = center
    valign = center
}

input-field {
    monitor =
    size = 280, 50
    outline_thickness = 2
    dots_size = 0.22
    dots_spacing = 0.25
    dots_center = true

    outer_color = rgb(138, 92, 246) rgb(72, 208, 224) 45deg
    inner_color = rgb(20, 21, 38)
    font_color = rgb(224, 226, 245)

    fade_on_empty = false
    placeholder_text = <span foreground="##7a7f9d">Password...</span>
    hide_input = false

    check_color = rgb(72, 208, 224)
    fail_color = rgb(236, 72, 153)
    fail_text = <i>$FAIL <b>($ATTEMPTS)</b></i>

    position = 0, -60
    halign = center
    valign = center
    shadow_passes = 2
    shadow_size = 8
    shadow_color = rgba(11, 12, 21, 0.6)
}
EOF

# ----------------------------------------------------------------------
# 4. Mako Notification Daemon
# ----------------------------------------------------------------------
echo "==> [Mako] Writing notification styling..."
backup_file "$MAKO_CONF"

cat << 'EOF' > "$MAKO_CONF"
font=JetBrainsMono Nerd Font 10
width=360
height=140
margin=12
padding=12
border-size=2
border-radius=8

background-color=#0b0c15fa
text-color=#e0e2f5
border-color=#8a5cf6
progress-color=over #48d0e0

default-timeout=6000
ignore-timeout=0
format=<b>%s</b>\n%b

[urgency=low]
border-color=#1e2038
default-timeout=4000

[urgency=normal]
border-color=#8a5cf6

[urgency=high]
border-color=#ec4899
text-color=#ffffff
default-timeout=0
EOF

# ----------------------------------------------------------------------
# 5. Waybar Configuration
# ----------------------------------------------------------------------
echo "==> [Waybar] Writing theme styles..."
cat << 'EOF' > "$WAYBAR_DIR/noctalia.css"
@define-color base         #0b0c15;
@define-color surface      #141526;
@define-color surface-alt  #1e2038;
@define-color text         #e0e2f5;
@define-color text-muted   #7a7f9d;

@define-color cyan         #48d0e0;
@define-color violet       #8a5cf6;
@define-color rose         #ec4899;

* {
    font-family: "JetBrainsMono Nerd Font", sans-serif;
    font-size: 13px;
    border: none;
    border-radius: 0;
}

window#waybar {
    background-color: alpha(@base, 0.85);
    color: @text;
    border-bottom: 2px solid @surface-alt;
}

#workspaces button {
    padding: 0 6px;
    color: @text-muted;
    border-radius: 6px;
    transition: all 0.2s ease;
}

#workspaces button.active {
    color: @cyan;
    background: @surface;
    border-bottom: 2px solid @violet;
}

#clock, #battery, #cpu, #memory, #network, #pulseaudio {
    padding: 2px 10px;
    margin: 4px 3px;
    background: @surface;
    border-radius: 8px;
    border: 1px solid @surface-alt;
}
EOF

if [ -f "$WAYBAR_STYLE" ]; then
    if ! grep -q "noctalia.css" "$WAYBAR_STYLE"; then
        backup_file "$WAYBAR_STYLE"
        sed -i '1i@import "noctalia.css";\n' "$WAYBAR_STYLE"
        echo "==> [Waybar] Imported noctalia.css into style.css"
    fi
else
    ln -sf "$WAYBAR_DIR/noctalia.css" "$WAYBAR_STYLE"
fi

# ----------------------------------------------------------------------
# 6. Kitty Terminal Configuration
# ----------------------------------------------------------------------
echo "==> [Kitty] Writing palette file..."
cat << 'EOF' > "$KITTY_DIR/noctalia.conf"
background            #0b0c15
foreground            #e0e2f5
selection_background  #1e2038
selection_foreground  #e0e2f5
url_color             #48d0e0
cursor                #48d0e0
cursor_text_color     #0b0c15

active_border_color    #8a5cf6
inactive_border_color  #141526
active_tab_background  #1e2038
active_tab_foreground  #e0e2f5
inactive_tab_background #0b0c15
inactive_tab_foreground #7a7f9d

color0  #141526
color1  #ec4899
color2  #10b981
color3  #f59e0b
color4  #8a5cf6
color5  #c084fc
color6  #48d0e0
color7  #e0e2f5

color8  #7a7f9d
color9  #f43f5e
color10 #34d399
color11 #fbbf24
color12 #a78bfa
color13 #e879f9
color14 #67e8f9
color15 #ffffff
EOF

if [ -f "$KITTY_CONF" ]; then
    if ! grep -q "include noctalia.conf" "$KITTY_CONF"; then
        backup_file "$KITTY_CONF"
        sed -i '1iinclude noctalia.conf\n' "$KITTY_CONF"
        echo "==> [Kitty] Included noctalia.conf in kitty.conf"
    fi
else
    echo "include noctalia.conf" > "$KITTY_CONF"
fi

# ----------------------------------------------------------------------
# 7. Rofi Configuration
# ----------------------------------------------------------------------
echo "==> [Rofi] Writing theme file..."
cat << 'EOF' > "$ROFI_DIR/noctalia.rasi"
* {
    bg-col:         #0b0c15;
    bg-surface:     #141526;
    bg-elevated:    #1e2038;
    fg-main:        #e0e2f5;
    fg-muted:       #7a7f9d;
    cyan:           #48d0e0;
    violet:         #8a5cf6;
    rose:           #ec4899;

    background-color: @bg-col;
    font: "JetBrainsMono Nerd Font 11";
}

window {
    width: 620px;
    border: 2px solid;
    border-color: @violet;
    border-radius: 10px;
    background-color: @bg-col;
}

mainbox {
    background-color: @bg-col;
    padding: 16px;
    children: [ inputbar, listview ];
}

inputbar {
    background-color: @bg-surface;
    border-radius: 8px;
    padding: 6px 10px;
    margin: 0px 0px 12px 0px;
    children: [ prompt, entry ];
}

prompt {
    background-color: @violet;
    padding: 4px 10px;
    text-color: @bg-col;
    border-radius: 6px;
    margin: 0px 8px 0px 0px;
}

entry {
    background-color: transparent;
    text-color: @fg-main;
    placeholder: "Search applications...";
    placeholder-color: @fg-muted;
    vertical-align: 0.5;
}

listview {
    background-color: transparent;
    columns: 1;
    lines: 7;
    spacing: 4px;
    cycle: false;
}

element {
    background-color: transparent;
    padding: 8px 12px;
    border-radius: 6px;
    text-color: @fg-main;
    children: [ element-icon, element-text ];
}

element selected {
    background-color: @bg-elevated;
    text-color: @cyan;
    border: 1px solid @violet;
}

element-icon {
    size: 22px;
    background-color: transparent;
    margin: 0px 10px 0px 0px;
}

element-text {
    background-color: transparent;
    text-color: inherit;
    vertical-align: 0.5;
}
EOF

if [ -f "$ROFI_CONF" ]; then
    if ! grep -q "@theme" "$ROFI_CONF"; then
        backup_file "$ROFI_CONF"
        echo '@theme "noctalia"' >> "$ROFI_CONF"
        echo "==> [Rofi] Set theme to noctalia in config.rasi"
    fi
else
    cat << 'EOF' > "$ROFI_CONF"
configuration {
    modi: "drun,run,window";
    show-icons: true;
    display-drun: "Apps";
}
@theme "noctalia"
EOF
fi

# ----------------------------------------------------------------------
# 8. GTK 3.0 & 4.0 Palette Overrides
# ----------------------------------------------------------------------
echo "==> [GTK 3/4] Deploying CSS palette overrides..."
backup_file "$GTK3_CSS"
backup_file "$GTK4_CSS"

cat << 'EOF' > "$GTK3_CSS"
@define-color accent_color #8a5cf6;
@define-color accent_bg_color #8a5cf6;
@define-color accent_fg_color #ffffff;

@define-color window_bg_color #0b0c15;
@define-color window_fg_color #e0e2f5;

@define-color view_bg_color #0b0c15;
@define-color view_fg_color #e0e2f5;

@define-color headerbar_bg_color #141526;
@define-color headerbar_fg_color #e0e2f5;
@define-color headerbar_border_color #1e2038;
@define-color headerbar_backdrop_color #0b0c15;

@define-color card_bg_color #141526;
@define-color card_fg_color #e0e2f5;

@define-color popover_bg_color #141526;
@define-color popover_fg_color #e0e2f5;

@define-color dialog_bg_color #141526;
@define-color dialog_fg_color #e0e2f5;

@define-color theme_bg_color #0b0c15;
@define-color theme_fg_color #e0e2f5;
@define-color theme_base_color #0b0c15;
@define-color theme_text_color #e0e2f5;
@define-color theme_selected_bg_color #8a5cf6;
@define-color theme_selected_fg_color #ffffff;
@define-color insensitive_bg_color #141526;
@define-color insensitive_fg_color #7a7f9d;
@define-color borders #1e2038;

window, dialog {
    background-color: @theme_bg_color;
    color: @theme_fg_color;
}

headerbar {
    background-color: @headerbar_bg_color;
    border-bottom: 1px solid @headerbar_border_color;
    color: @headerbar_fg_color;
}

entry {
    background-color: #141526;
    color: #e0e2f5;
    border: 1px solid #1e2038;
    border-radius: 6px;
}

entry:focus {
    border-color: #8a5cf6;
}

button {
    background-color: #141526;
    color: #e0e2f5;
    border: 1px solid #1e2038;
    border-radius: 6px;
}

button:hover {
    background-color: #1e2038;
    border-color: #8a5cf6;
}

button:active {
    background-color: #8a5cf6;
    color: #ffffff;
}

scrollbar slider {
    background-color: #1e2038;
    border-radius: 8px;
    min-width: 6px;
    min-height: 6px;
}

scrollbar slider:hover {
    background-color: #8a5cf6;
}
EOF

ln -sf "$GTK3_CSS" "$GTK4_CSS"

# ----------------------------------------------------------------------
# 9. Cursor & GTK Settings
# ----------------------------------------------------------------------
echo "==> [Cursor & GTK] Configuring XCursor fallback and GTK settings..."
cat << EOF > "$INDEX_THEME"
[Icon Theme]
Name=Default
Comment=Default Cursor Theme
Inherits=$CURSOR_THEME
EOF

backup_file "$GTK3_SETTINGS"
cat << EOF > "$GTK3_SETTINGS"
[Settings]
gtk-cursor-theme-name=$CURSOR_THEME
gtk-cursor-theme-size=$CURSOR_SIZE
gtk-font-name=JetBrainsMono Nerd Font 10
gtk-application-prefer-dark-theme=1
EOF

if command -v gsettings &>/dev/null; then
    gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_THEME" || true
    gsettings set org.gnome.desktop.interface cursor-size "$CURSOR_SIZE" || true
    gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" || true
fi

# ----------------------------------------------------------------------
# 10. Reload Running Services
# ----------------------------------------------------------------------
echo "==> Reloading environments..."

if command -v hyprctl &>/dev/null; then
    hyprctl reload || true
    hyprctl setcursor "$CURSOR_THEME" "$CURSOR_SIZE" || true
fi

if pgrep -x waybar > /dev/null; then
    pkill waybar || true
    sleep 0.3
    waybar & disown
fi

if pgrep -x kitty > /dev/null; then
    pkill -USR1 kitty || true
fi

if pgrep -x mako > /dev/null; then
    makoctl reload || true
fi

# Live-reload or launch Eww widget
if command -v eww &>/dev/null; then
    echo "==> Starting Eww desktop widget..."
    eww daemon || true
    eww reload || true
    eww open desktop_card || true
else
    echo "==> [Notice] 'eww' binary not found. Install 'eww-wayland' to render the on-screen widget."
fi

echo "==> Noctalia deployment complete across all desktop layers."