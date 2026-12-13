---@type LazyPluginSpec
local M = {
  "barrientosvctor/abyss.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "abyss"
end

return M
