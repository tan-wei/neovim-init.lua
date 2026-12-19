---@type LazyPluginSpec
local M = {
  "karb94/neoscroll.nvim",
  event = "VeryLazy",
  cond = function()
    return not require("util.client").has_native_smooth_scroll()
  end,
}

M.opts = {
  performance_mode = true,
}

return M
