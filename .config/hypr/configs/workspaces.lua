--------------------
---- WORKSPACES ----
--------------------

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
hl.workspace_rule({
    workspace  = "1",
    persistent = true,
})

hl.workspace_rule({
    workspace  = "2",
    persistent = true,
})

hl.workspace_rule({
    workspace  = "3",
    persistent = true,
})

hl.workspace_rule({
    workspace  = "4",
    persistent = true,
})

hl.workspace_rule({
    workspace  = "5",
    persistent = true,
})


hl.config({
    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
    },
})
