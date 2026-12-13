---@type LazyPluginSpec
local M = {
  "miikanissi/modus-themes.nvim",
  lazy = true,
}

M.init = function()
  vim.g.molokai_original = 0
  vim.g.rehash256 = 1

  require("util.colorschemes").register {
    "modus",
    "modus_vivendi",
  }
end

return M
