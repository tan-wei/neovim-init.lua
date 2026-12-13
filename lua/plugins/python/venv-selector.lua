---@type LazyPluginSpec
local M = {
  "linux-cultist/venv-selector.nvim",
  dependencies = {
    "mfussenegger/nvim-dap-python",
  },
  ft = "python",
  cmd = "VenvSelect",
}

M.config = true

return M
