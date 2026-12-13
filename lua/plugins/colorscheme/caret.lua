---@type LazyPluginSpec
local M = {
  "projekt0n/caret.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "caret"
end

M.config = true

return M
