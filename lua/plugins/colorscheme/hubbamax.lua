---@type LazyPluginSpec
local M = {
  "alexpasmantier/hubbamax.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "hubbamax"
end

return M
