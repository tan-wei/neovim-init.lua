---@type LazyPluginSpec
local M = {
  "ianklapouch/wildberries.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "wildberries"
end

return M
