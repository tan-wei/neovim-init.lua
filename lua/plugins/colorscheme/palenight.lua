---@type LazyPluginSpec
local M = {
  "alexmozaidze/palenight.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "palenight"
end

return M
