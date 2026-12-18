---@type LazyPluginSpec
local M = {
  "eduardotlc/lain-dark.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "lain-dark"
  require("util.colorschemes").register "lain-dark-cold"
  require("util.colorschemes").register "lain-dark-soft"
end

return M
