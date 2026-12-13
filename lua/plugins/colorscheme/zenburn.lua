---@type LazyPluginSpec
local M = {
  "phha/zenburn.nvim",
  lazy = true,
  config = true,
}

M.init = function()
  require("util.colorschemes").register "zenburn"
end

return M
