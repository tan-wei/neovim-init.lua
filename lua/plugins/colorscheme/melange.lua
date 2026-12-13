---@type LazyPluginSpec
local M = {
  "savq/melange-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "melange"
end

return M
