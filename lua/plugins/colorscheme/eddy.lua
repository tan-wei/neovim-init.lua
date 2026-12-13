---@type LazyPluginSpec
local M = {
  "m-mead/eddy.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "eddy"
end

return M
