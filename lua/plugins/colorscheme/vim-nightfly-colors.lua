---@type LazyPluginSpec
local M = {
  "bluz71/vim-nightfly-colors",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nightfly"
end

return M
