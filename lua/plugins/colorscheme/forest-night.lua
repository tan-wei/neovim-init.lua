---@type LazyPluginSpec
local M = {
  "adibhanna/forest-night.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "forest-night"
end

return M
