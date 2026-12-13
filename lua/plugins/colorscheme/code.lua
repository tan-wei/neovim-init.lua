---@type LazyPluginSpec
local M = {
  "gmr458/cold.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cold"
end

return M
