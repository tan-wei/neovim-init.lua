---@type LazyPluginSpec
local M = {
  "S-Spektrum-M/odyssey.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "odyssey"
end

return M
