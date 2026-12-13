---@type LazyPluginSpec
local M = {
  "nrawc/astigmatism.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "astigmatism"
end

return M
