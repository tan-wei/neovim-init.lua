---@type LazyPluginSpec
local M = {
  "mikesmithgh/gruvsquirrel.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "gruvsquirrel"
end

return M
