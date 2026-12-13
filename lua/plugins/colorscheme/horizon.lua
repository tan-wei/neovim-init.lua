---@type LazyPluginSpec
local M = {
  "akinsho/horizon.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "horizon"
end

return M
