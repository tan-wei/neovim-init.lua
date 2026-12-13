---@type LazyPluginSpec
local M = {
  "xero/miasma.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "miasma"
end

return M
