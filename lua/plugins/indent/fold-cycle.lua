---@type LazyPluginSpec
local M = {
  "jghauser/fold-cycle.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.config = true

return M
