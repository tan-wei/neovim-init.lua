---@type LazyPluginSpec
local M = {
  "Tsuzat/NeoSolarized.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "NeoSolarized"
end

return M
