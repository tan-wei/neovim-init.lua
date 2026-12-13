---@type LazyPluginSpec
local M = {
  "GasimGasimzada/intent.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "intent"
end

return M
