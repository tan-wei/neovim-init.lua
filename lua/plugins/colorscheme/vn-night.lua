---@type LazyPluginSpec
local M = {
  "nxvu699134/vn-night.nvim",
  lazy = true,
}

M.init = function()
  vim.g.one_allow_italics = 1
  require("util.colorschemes").register "vn-night"
end

return M
