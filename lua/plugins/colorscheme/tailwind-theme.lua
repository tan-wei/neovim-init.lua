---@type LazyPluginSpec
local M = {
  "NisonChrist/tailwind-theme.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tailwind-theme"
end

M.config = true

return M
