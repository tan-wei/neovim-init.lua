---@type LazyPluginSpec
local M = {
  "lunarvim/darkplus.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "darkplus"
end

return M
