---@type LazyPluginSpec
local M = {
  "aisk/kukishinobu.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "kukishinobu"
end

return M
