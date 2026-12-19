---@type LazyPluginSpec
local M = {
  "gregorias/coerce.nvim",
  dependencies = {
    "gregorias/coop.nvim",
    "folke/which-key.nvim",
  },
  event = "VeryLazy",
}

M.config = true

return M
