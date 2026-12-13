---@type LazyPluginSpec
local M = {
  "tourcoder/larn.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "larn"
end

return M
