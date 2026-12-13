---@type LazyPluginSpec
local M = {
  "ptdewey/monalisa-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "monalisa"
end

return M
