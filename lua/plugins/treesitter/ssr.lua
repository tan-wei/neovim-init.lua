---@type LazyPluginSpec
local M = {
  "cshuaimin/ssr.nvim",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.config = true

return M
