---@type LazyPluginSpec
local M = {
  "aaronik/Treewalker.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  highlight = true,
}

return M
