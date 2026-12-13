---@type LazyPluginSpec
local M = {
  "qaptoR-nvim/chocolatier.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "chocolatier"
end

M.config = true

return M
