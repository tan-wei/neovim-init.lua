---@type LazyPluginSpec
local M = {
  "dont-be-evil-company/retro-theme.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "retro-theme"
end

M.config = function()
  require("retro-theme").load()
end

return M
