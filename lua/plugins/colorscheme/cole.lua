---@type LazyPluginSpec
local M = {
  "thekylehuang/cole.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cole"
end

return M
