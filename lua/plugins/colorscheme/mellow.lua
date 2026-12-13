---@type LazyPluginSpec
local M = {
  "mellow-theme/mellow.nvim",
  lazy = true,
}

M.init = function()
  vim.g.mellow_italic_comments = true
  vim.g.mellow_italic_keywords = true
  vim.g.mellow_italic_booleans = true
  vim.g.mellow_italic_functions = true
  vim.g.mellow_italic_variables = true
  vim.g.mellow_bold_comments = true
  vim.g.mellow_bold_keywords = true
  vim.g.mellow_bold_booleans = true
  vim.g.mellow_bold_functions = true
  vim.g.mellow_bold_variables = true
  vim.g.mellow_transparent = false
  require("util.colorschemes").register "mellow"
end

return M
