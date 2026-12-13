---@type LazyPluginSpec
local M = {
  "lifepillar/vim-gruvbox8",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "gruvbox8"
end

return M
