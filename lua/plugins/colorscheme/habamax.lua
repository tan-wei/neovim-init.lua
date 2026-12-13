---@type LazyPluginSpec
local M = {
  "ntk148v/habamax.nvim",
  dependencies = {
    "rktjmp/lush.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "habamax.nvim"
end

return M
