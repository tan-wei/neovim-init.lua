---@type LazyPluginSpec
local M = {
  "maxmx03/solarized.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "solarized"
end

M.config = true

return M
