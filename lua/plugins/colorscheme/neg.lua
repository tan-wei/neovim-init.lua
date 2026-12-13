---@type LazyPluginSpec
local M = {
  "neg-serg/neg.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "neg"
end

M.config = true

return M
