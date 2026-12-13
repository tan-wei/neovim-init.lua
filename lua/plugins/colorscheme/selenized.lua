---@type LazyPluginSpec
local M = {
  "calind/selenized.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "selenized"
end

return M
