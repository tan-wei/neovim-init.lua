---@type LazyPluginSpec
local M = {
  "AmberLehmann/candyland.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "candyland"
end

return M
