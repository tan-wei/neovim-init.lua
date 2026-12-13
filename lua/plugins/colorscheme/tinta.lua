---@type LazyPluginSpec
local M = {
  "arxngr/tinta.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tinta"
end

M.opts = {
  transparent = false,
  palette = "tinta-darker",
}

return M
