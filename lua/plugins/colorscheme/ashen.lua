---@type LazyPluginSpec
local M = {
  "ficd0/ashen.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "ashen"
end

M.opts = {}

return M
