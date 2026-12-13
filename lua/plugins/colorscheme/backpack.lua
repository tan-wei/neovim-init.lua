---@type LazyPluginSpec
local M = {
  "Mitch1000/backpack.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "backpack"
end

M.config = true

return M
