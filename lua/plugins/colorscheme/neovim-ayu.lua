---@type LazyPluginSpec
local M = {
  "Shatur/neovim-ayu",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "ayu-dark"
end

return M
