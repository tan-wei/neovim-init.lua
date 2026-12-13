---@type LazyPluginSpec
local M = {
  "sugiura-hiromiti/newt.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "newt"
end

M.config = function()
  require("newt").setup()
end

return M
