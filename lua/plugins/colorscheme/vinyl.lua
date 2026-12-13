---@type LazyPluginSpec
local M = {
  "kamil-stachowski/vinyl.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "vinyl"
end

M.config = true

return M
