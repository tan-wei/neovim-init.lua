---@type LazyPluginSpec
local M = {
  "drewxs/ash.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "ash"
end

return M
