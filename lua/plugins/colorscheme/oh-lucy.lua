---@type LazyPluginSpec
local M = {
  "yazeed1s/oh-lucy.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "oh-lucy"
end

return M
