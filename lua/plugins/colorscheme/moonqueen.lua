---@type LazyPluginSpec
local M = {
  "sailorfe/moonqueen.nvim",
  dependencies = {
    "rktjmp/lush.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "moonqueen"
end

return M
