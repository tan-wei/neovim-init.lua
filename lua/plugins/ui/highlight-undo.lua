---@type LazyPluginSpec
local M = {
  "tzachar/highlight-undo.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  duration = 1000,
}

return M
