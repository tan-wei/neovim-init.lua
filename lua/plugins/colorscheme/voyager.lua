---@type LazyPluginSpec
local M = {
  "KimJBaran/voyager.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "voyager"
end

return M
