---@type LazyPluginSpec
local M = {
  "wurli/cobalt.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cobalt"
end

return M
