---@type LazyPluginSpec
local M = {
  "nanotech/jellybeans.vim",
  lazy = true,
}

M.init = function()
  vim.g.jellybeans_use_term_italics = 1

  require("util.colorschemes").register "jellybeans"
end

return M
