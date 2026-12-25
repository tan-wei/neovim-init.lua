---@type LazyPluginSpec
local M = {
  "ckolkey/ts-node-action",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  event = { "BufReadPost", "BufNewFile" },
  cmd = "NodeAction",
}

M.opts = {}

return M
