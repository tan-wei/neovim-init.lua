---@type LazyPluginSpec
local M = {
  "zootedb0t/citruszest.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "citruszest"
end

return M
