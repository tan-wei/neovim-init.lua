---@type LazyPluginSpec
local M = {
  "Nagato-Yuzuru/bang.nvim",
  cond = function()
    return not require("util.os").is_windows()
  end,
  event = { "BufReadPost", "BufNewFile" },
  cmd = { "Bang" },
}

return M
