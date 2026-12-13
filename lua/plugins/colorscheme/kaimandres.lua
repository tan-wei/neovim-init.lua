---@type LazyPluginSpec
local M = {
  "MartelleV/kaimandres.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "kaimandres"
end

M.config = true

return M
