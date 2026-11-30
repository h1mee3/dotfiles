--------------------------------------------------------------------------------
-- Hyprland Lua Configuration
-- Converted to the new Hyprland Lua standard
--------------------------------------------------------------------------------

-- Configure package.path to discover modular configs in ~/.config/hypr
local config_dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr"
package.path = config_dir .. "/?.lua;" .. config_dir .. "/configs/?.lua;" .. package.path

-- Load modular configuration files
require("configs.monitors")
require("configs.env")
require("configs.autostart")
require("configs.inputs")
require("configs.windows")
require("configs.workspaces")
require("configs.layers")
require("configs.keybind")

-- Compatibility aliases for external tools (e.g. hyprctl dispatch exit)
exit = hl.dsp.exit()




-- For Noctalia Color templates
require("noctalia").apply_theme()
