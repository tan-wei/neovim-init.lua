---@type LazyPluginSpec
local M = {
  "srcery-colors/srcery-vim",
  lazy = true,
}

M.init = function()
  vim.g.srcery_italic = 1
  vim.g.srcery_bold = 1
  vim.g.srcery_underline = 1
  vim.g.srcery_undercurl = 1
  vim.g.srcery_inverse = 1
  require("util.colorschemes").register "srcery"
end

return M
