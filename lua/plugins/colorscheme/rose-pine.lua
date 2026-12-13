---@type LazyPluginSpec
local M = {
  "rose-pine/neovim",
  name = "rose-pine",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "rose-pine",
    "rose-pine-main",
    "rose-pine-moon",
  }
end

return M
