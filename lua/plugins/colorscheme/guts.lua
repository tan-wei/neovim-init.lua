---@type LazyPluginSpec
local M = {
  "vossenwout/guts.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "guts"
end

return M
