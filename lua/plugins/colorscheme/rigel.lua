---@type LazyPluginSpec
local M = {
  "tan-wei/rigel.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "rigel"
end

return M
