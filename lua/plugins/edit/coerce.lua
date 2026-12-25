---@type LazyPluginSpec
local M = {
  "gregorias/coerce.nvim",
  dependencies = {
    "gregorias/coop.nvim",
    "folke/which-key.nvim",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.config = true

return M
