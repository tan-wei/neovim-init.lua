---@type LazyPluginSpec
local M = {
  "kcayme/bearded-arc.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "bearded-arc"
end

M.opts = {
  plugins = {
    all = true,
  },
}

return M
