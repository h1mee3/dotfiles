-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
    general = {
        gaps_in     = 6,
        gaps_out    = 10,
        border_size = 2,

        -- Catppuccin Mocha: Purple to Blue gradient (matches waybar theme)
        col = {
            active_border   = { colors = { "rgba(cba6f7ff)", "rgba(89b4faff)" }, angle = 45 },
            inactive_border = "rgba(1e1e2eff)",
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding         = 12,
        active_opacity   = 1.0,
        inactive_opacity = 0.92,

        shadow = {
            enabled = true,
            range   = 15,
            color   = "rgba(00000066)",
        },

        blur = {
            enabled        = true,
            size           = 4,
            passes         = 1,
            vibrancy       = 0.1696,
            ignore_opacity = true,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Bezier curves
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("myBezier",     { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })

-- Animations
hl.animation({ leaf = "windows",    enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1.94, bezier = "default",      style = "fade" })
hl.animation({ leaf = "layers",     enabled = true, speed = 2,    bezier = "default",      style = "fade" })

-- Window rules
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

hl.window_rule({
    name   = "noctalia-settings",
    match  = { class = "dev.noctalia.Noctalia" },
    float  = true,
    size   = "1080 920",
    center = true,
})

hl.window_rule({
    name   = "uxplay-mirror",
    match  = { class = "(?i).*uxplay.*" },
    float  = true,
    center = true,
})



