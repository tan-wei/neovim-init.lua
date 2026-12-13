---@type LazyPluginSpec
local M = {
  "niyabits/calvera-dark.nvim",
  lazy = true,
}

M.init = function()
  vim.g.calvera_italic_keywords = false
  vim.g.calvera_borders = true
  vim.g.calvera_contrast = true
  vim.g.calvera_hide_eob = true
  require("util.colorschemes").register "calvera"
end

return M
