---@type LazyPluginSpec
local M = {
  "sirzif/blade.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "blade"
end

M.config = true

return M
