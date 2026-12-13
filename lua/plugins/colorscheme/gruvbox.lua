---@type LazyPluginSpec
local M = {
  "ellisonleao/gruvbox.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "gruvbox"
end

return M
