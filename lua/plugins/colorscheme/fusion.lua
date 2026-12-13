---@type LazyPluginSpec
local M = {
  "lfenzo/fusion.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "fusion"
end

return M
