---@type LazyPluginSpec
local M = {
  "LuxVim/lux.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "lux-vesper",
    "lux-umbra",
  }
end

return M
