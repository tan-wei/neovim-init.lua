---@type LazyPluginSpec
local M = {
  "jakubkarlicek/molokai-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "molokai-nvim"
end

M.config = function()
  require("molokai-nvim").setup()
end

return M
