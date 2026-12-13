---@type LazyPluginSpec
local M = {
  "catppuccin/nvim",
  name = "catppuccin",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "catppuccin",
    "catppuccin-frappe",
    "catppuccin-macchiato",
    "catppuccin-mocha",
  }
end

M.config = true

return M
