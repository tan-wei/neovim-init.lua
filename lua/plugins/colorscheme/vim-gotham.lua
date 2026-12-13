---@type LazyPluginSpec
local M = {
  "whatyouhide/vim-gotham",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "gotham256"
end

return M
