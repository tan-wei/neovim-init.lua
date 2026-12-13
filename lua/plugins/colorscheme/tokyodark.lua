---@type LazyPluginSpec
local M = {
  "tiagovla/tokyodark.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tokyodark"
end

return M
