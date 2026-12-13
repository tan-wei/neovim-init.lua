---@type LazyPluginSpec
local M = {
  "gbprod/nord.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nord"
end

M.config = true

return M
