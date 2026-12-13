---@type LazyPluginSpec
local M = {
  "vague-theme/vague.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "vague"
end

M.config = true

return M
