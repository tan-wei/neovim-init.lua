---@type LazyPluginSpec
local M = {
  "Kalidozza-theme/neovim",
  name = "Kalidozza",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "kalidozza"
end

return M
