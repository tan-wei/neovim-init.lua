---@type LazyPluginSpec
local M = {
  "r1cardohj/zzz.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "zzz"
end

return M
