---@type LazyPluginSpec
local M = {
  "felipeagc/fleet-theme-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "fleet"
end

return M
