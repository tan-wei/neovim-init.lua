---@type LazyPluginSpec
local M = {
  "cshuaimin/ssr.nvim",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  lazy = true,
}

M.config = true

return M
