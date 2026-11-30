---------------------
---- LAYER RULES ----
---------------------

-- Notifications Layer Configuration
hl.layer_rule({
    name         = "notifications-layer",
    match        = { namespace = "notifications" },
    animation    = "slide top",
    blur         = true,
    ignore_alpha = 0.5,
})

-- Rofi Layer Configuration
hl.layer_rule({
    name         = "rofi-layer",
    match        = { namespace = "rofi" },
    animation    = "fade",
    blur         = true,
    ignore_alpha = 0.5,
})

-- Nwg-dock-hyprland Layer Configuration
hl.layer_rule({
    name      = "nwg-dock-layer",
    match     = { namespace = "nwg-dock-hyprland" },
    animation = "slide bottom",
})

-- Noctalia Acrylic Blur & Layer Rules
hl.layer_rule({
    name         = "noctalia-blur",
    match        = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    blur         = true,
    ignore_alpha = 0.5,
    blur_popups  = true,
    no_anim      = true,
})

