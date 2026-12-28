---@type LazyPluginSpec
local M = {
  "isak102/ghostty.nvim",
  ft = "ghostty",
  cond = function()
    return vim.fn.executable "ghostty" == 1
  end,
  opts = {},
}

return M
