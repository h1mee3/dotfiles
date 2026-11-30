-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
------------------
---- MONITORS ----
------------------

-- HDMI monitor
hl.monitor({
    output   = "DP-1",
    mode     = "1920x1080@200",
    position = "auto",
    scale    = 1,
})

hl.monitor({
    output   = "DP-2",
    mode     = "1920x1080@200",
    position = "auto",
    scale    = 1,
})

-- Virtual Display for iPad 7th Gen (Native: 2160x1620 @ 60Hz)
hl.monitor({
    output   = "HEADLESS-1",
    mode     = "2160x1620@60",
    position = "auto",
    scale    = 1.5,
})

-- Fallback for unknown monitors
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})
