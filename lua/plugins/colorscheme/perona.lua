---@type LazyPluginSpec
local M = {
  "sailorfe/perona.nvim",
  dependencies = {
    "rktjmp/lush.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "perona"
end

return M
