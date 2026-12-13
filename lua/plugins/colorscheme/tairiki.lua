---@type LazyPluginSpec
local M = {
  "deparr/tairiki.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tairiki"
end

return M
