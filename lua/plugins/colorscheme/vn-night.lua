---@type LazyPluginSpec
local M = {
  "nxvu699134/vn-night.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "vn-night"
end

return M
