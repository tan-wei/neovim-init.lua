---@type LazyPluginSpec
local M = {
  "savq/melange-nvim",
  lazy = true,
}

M.init = function()
  vim.g.jellybeans_use_term_italics = 1

  require("util.colorschemes").register "melange"
end

return M
