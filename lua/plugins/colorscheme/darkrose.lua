---@type LazyPluginSpec
local M = {
  "water-sucks/darkrose.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "darkrose"
end

return M
