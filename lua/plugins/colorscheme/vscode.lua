---@type LazyPluginSpec
local M = {
  "Mofiqul/vscode.nvim",
  lazy = true,
}

M.init = function()
  vim.g.one_allow_italics = 1
  require("util.colorschemes").register "vscode"
end

M.config = true

return M
