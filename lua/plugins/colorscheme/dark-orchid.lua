---@type LazyPluginSpec
local M = {
  "dark-orchid/neovim",
  name = "dark-orchid",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "dark-orchid"
end

M.config = function()
  require("dark-orchid").setup()
end

return M
