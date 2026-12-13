---@type LazyPluginSpec
local M = {
  "gmr458/vscode_modern_theme.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "vscode_modern"
end

M.config = function()
  require("vscode_modern").setup {
    cursorline = true,
    transparent_background = false,
    nvim_tree_darker = false,
  }
end

return M
