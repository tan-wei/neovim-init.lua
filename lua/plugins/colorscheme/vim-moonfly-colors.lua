---@type LazyPluginSpec
local M = {
  "bluz71/vim-moonfly-colors",
  lazy = true,
}

M.init = function()
  vim.g.moonflyCursorColor = true
  vim.g.moonflyItalics = true
  vim.g.moonflyNormalFloat = true
  vim.g.moonflyTerminalColors = false
  vim.g.moonflyUndercurls = true
  vim.g.moonflyVirtualTextColor = true
  vim.g.moonflyWinSeparator = 1
  require("util.colorschemes").register "moonfly"
end

return M
