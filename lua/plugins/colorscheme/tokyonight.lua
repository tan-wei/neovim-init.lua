---@type LazyPluginSpec
local M = {
  "folke/tokyonight.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "tokyonight",
    "tokyonight-storm",
    "tokyonight-night",
    "tokyonight-moon",
  }
end

return M
