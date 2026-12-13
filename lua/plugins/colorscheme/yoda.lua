---@type LazyPluginSpec
local M = {
  "harukikuri/yoda.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "yoda"
end

return M
