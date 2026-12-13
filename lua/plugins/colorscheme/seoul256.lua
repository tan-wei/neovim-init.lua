---@type LazyPluginSpec
local M = {
  "junegunn/seoul256.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "seoul256"
end

return M
