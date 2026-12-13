---@type LazyPluginSpec
local M = {
  "arturgoms/moonbow.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "moonbow"
end

return M
