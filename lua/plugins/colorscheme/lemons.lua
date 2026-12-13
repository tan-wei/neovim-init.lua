---@type LazyPluginSpec
local M = {
  "lkusiani/Lemons.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "lemons"
end

M.config = function()
  require("lemons").setup()
end

return M
