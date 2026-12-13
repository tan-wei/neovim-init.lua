---@type LazyPluginSpec
local M = {
  "chaserensberger/christmas.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "christmas"
end

return M
