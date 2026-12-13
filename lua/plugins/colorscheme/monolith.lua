---@type LazyPluginSpec
local M = {
  "dgrco/monolith.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "monolith"
end

return M
