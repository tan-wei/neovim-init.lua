---@type LazyPluginSpec
local M = {
  "ab-dx/ares.nvim",
  dependencies = {
    "rktjmp/lush.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "ares"
end

return M
