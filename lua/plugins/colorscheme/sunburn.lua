---@type LazyPluginSpec
local M = {
  "loganswartz/sunburn.nvim",
  dependencies = {
    "loganswartz/polychrome.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "sunburn"
end

return M
