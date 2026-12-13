---@type LazyPluginSpec
local M = {
  "wesleimp/min-theme.nvim",
  name = "min-dark",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "min-dark"
end

return M
