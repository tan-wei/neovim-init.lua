---@type LazyPluginSpec
local M = {
  "marekh19/meowsoot.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "meowsoot"
end

M.opts = {
  plugins = {
    all = true,
  },
}

return M
