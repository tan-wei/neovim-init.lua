---@type LazyPluginSpec
local M = {
  "ghillb/cybu.nvim",
  dependencies = {
    "nvim-tree/nvim-web-devicons",
    "nvim-lua/plenary.nvim",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  exclude = require("util.filetypes").ui_exclude(),
}

return M
