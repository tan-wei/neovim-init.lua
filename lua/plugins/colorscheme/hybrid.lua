---@type LazyPluginSpec
local M = {
  "HoNamDuong/hybrid.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "hybrid"
end

return M
