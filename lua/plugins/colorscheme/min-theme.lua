---@type LazyPluginSpec
local M = {
  "datsfilipe/min-theme.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "min-theme"
end

M.config = true

return M
