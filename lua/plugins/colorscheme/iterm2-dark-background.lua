---@type LazyPluginSpec
local M = {
  "daaanny90/iterm2-dark-background.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "iterm2-dark-background"
end

M.config = function()
  require("iterm2dark").setup()
end

return M
