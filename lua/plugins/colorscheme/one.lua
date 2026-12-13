---@type LazyPluginSpec
local M = {
  "dgrco/one.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "one"
end

return M
