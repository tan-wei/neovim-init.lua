---@type LazyPluginSpec
local M = {
  "voylin/godot_color_theme",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "godot"
end

return M
