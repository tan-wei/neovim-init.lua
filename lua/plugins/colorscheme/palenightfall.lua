---@type LazyPluginSpec
local M = {
  "JoosepAlviste/palenightfall.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "palenightfall"
end

return M
