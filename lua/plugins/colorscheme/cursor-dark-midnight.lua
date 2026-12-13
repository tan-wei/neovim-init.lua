---@type LazyPluginSpec
local M = {
  "joselrodrigues/cursor-dark-midnight.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cursor-dark-midnight"
end

return M
