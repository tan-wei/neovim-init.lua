---@type LazyPluginSpec
local M = {
  "xero/evangelion.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "evangelion"
end

return M
