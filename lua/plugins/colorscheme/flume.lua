---@type LazyPluginSpec
local M = {
  "mitander/flume.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "flume-dusk",
    "flume-mira",
  }
end

return M
