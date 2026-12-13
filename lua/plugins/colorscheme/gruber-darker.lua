---@type LazyPluginSpec
local M = {
  "blazkowolf/gruber-darker.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "gruber-darker"
end

M.config = true

return M
