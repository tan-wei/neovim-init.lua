---@type LazyPluginSpec
local M = {
  "1995parham/naz.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "naz"
end

return M
