---@type LazyPluginSpec
local M = {
  "daaanny90/zed.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "zed-ayu-mirage",
    "zed-blueprint",
    "zed-graph-paper",
    "zed-macos-classic-dark",
    "zed-one-dark",
    "zed-oscilloscope",
  }
end

return M
