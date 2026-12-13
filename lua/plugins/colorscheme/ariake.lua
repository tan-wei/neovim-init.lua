---@type LazyPluginSpec
local M = {
  "jim-at-jibba/ariake.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "ariake"
end

return M
