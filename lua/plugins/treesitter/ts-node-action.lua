---@type LazyPluginSpec
local M = {
  "ckolkey/ts-node-action",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {}

return M
