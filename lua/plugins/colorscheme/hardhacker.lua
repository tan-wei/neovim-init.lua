---@type LazyPluginSpec
local M = {
  "hardhackerlabs/theme-vim",
  name = "hardhacker",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "hardhacker"
end

return M
