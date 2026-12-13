---@type LazyPluginSpec
local M = {
  "kurund/atomic.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "atomic"
end

M.opts = {
  style = "default", -- "dark"
}

return M
