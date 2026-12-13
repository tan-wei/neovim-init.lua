---@type LazyPluginSpec
local M = {
  "dont-be-evil-company/vhs-era-theme.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "vhs-era-theme"
end

M.config = true

return M
