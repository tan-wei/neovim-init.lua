---@type LazyPluginSpec
local M = {
  "bergholmm/cursor-dark.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cursor-dark"
end

return M
