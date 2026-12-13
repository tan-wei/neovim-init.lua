---@type LazyPluginSpec
local M = {
  "adisen99/codeschool.nvim",
  lazy = true,
}

M.init = function()
  vim.g.codeschool_contrast_dark = "hard"
  require("util.colorschemes").register "codeschool"
end

return M
