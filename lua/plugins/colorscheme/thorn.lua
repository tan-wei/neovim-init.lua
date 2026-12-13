---@type LazyPluginSpec
local M = {
  "jpwol/thorn.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "thorn"
end

M.opts = {}

return M
