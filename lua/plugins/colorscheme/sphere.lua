---@type LazyPluginSpec
local M = {
  "devoc09/sphere.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "sphere"
end

return M
