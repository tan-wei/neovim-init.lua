---@type LazyPluginSpec
local M = {
  "DeviusVim/deviuspro.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "deviuspro"
end

return M
