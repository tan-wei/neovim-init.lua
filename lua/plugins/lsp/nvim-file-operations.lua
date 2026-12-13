---@type LazyPluginSpec
local M = {
  "Crysthamus/nvim-file-operations",
  dependencies = {
    "nvim-tree/nvim-tree.lua",
  },
  event = "LspAttach",
  enabled = true,
}

M.config = true

return M
