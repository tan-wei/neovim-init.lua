---@type LazyPluginSpec
local M = {
  "paul-han-gh/tomorrow.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tomorrow-night"
end

M.config = function()
  require("tomorrow").setup()
end

return M
