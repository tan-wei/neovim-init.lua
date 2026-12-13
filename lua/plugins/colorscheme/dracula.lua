---@type LazyPluginSpec
local M = {
  "dracula/vim",
  name = "dracula",
  lazy = true,
}

M.init = function()
  vim.g.molokai_original = 0
  vim.g.rehash256 = 1

  require("util.colorschemes").register "dracula"
end

return M
