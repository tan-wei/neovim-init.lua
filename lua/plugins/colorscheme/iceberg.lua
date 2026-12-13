---@type LazyPluginSpec
local M = {
  "oahlen/iceberg.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "iceberg"
end

return M
