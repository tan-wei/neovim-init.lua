---@type LazyPluginSpec
local M = {
  "ckolkey/ts-node-action",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  cmd = "NodeAction",
}

M.opts = {}

return M
