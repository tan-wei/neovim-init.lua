---@type LazyPluginSpec
local M = {
  "Zira3l137/ultraviolet.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "ultraviolet"
end

return M
