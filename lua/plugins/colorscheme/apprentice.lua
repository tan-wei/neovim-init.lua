---@type LazyPluginSpec
local M = {
  "adisen99/apprentice.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "apprentice"
end

return M
