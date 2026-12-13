---@type LazyPluginSpec
local M = {
  "dchinmay2/alabaster.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "alabaster"
end

return M
