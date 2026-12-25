---@type LazyPluginSpec
local M = {
  "davisssamuel/graphite.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "graphite"
end

return M
