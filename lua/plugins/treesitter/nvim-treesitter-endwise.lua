---@type LazyPluginSpec
local M = {
  "RRethy/nvim-treesitter-endwise",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  event = { "BufReadPost", "BufNewFile" },
}

return M
