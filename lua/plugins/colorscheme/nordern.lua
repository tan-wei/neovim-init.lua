---@type LazyPluginSpec
local M = {
  "fcancelinha/nordern.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nordern"
end

return M
