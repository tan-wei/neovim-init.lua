---@type LazyPluginSpec
local M = {
  "gabfelix/mudworld.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "mudworld"
end

M.config = true

return M
