---@type LazyPluginSpec
local M = {
  "kbraggins/duskhaven.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "duskhaven"
end

return M
