---@type LazyPluginSpec
local M = {
  "eggfriedrice24/eggfriedrice.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "eggfriedrice"
end

M.config = true

return M
