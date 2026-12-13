---@type LazyPluginSpec
local M = {
  "dybdeskarphet/min.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "min"
end

M.config = true

return M
