---@type LazyPluginSpec
local M = {
  "NopAngel/nimmy.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nimmy"
end

return M
