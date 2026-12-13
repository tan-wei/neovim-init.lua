---@type LazyPluginSpec
local M = {
  "RostislavArts/naysayer.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "naysayer"
end

return M
