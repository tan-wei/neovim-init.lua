---@type LazyPluginSpec
local M = {
  "ramojus/mellifluous.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "mellifluous"
end

return M
