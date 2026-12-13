---@type LazyPluginSpec
local M = {
  "ishan9299/modus-theme-vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "modus-vivendi"
end

return M
