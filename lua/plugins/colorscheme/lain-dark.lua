---@type LazyPluginSpec
local M = {
  "eduardotlc/lain-dark.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "laindark"
  require("util.colorschemes").register "laindark-cold"
  require("util.colorschemes").register "laindark-soft"
end

return M
