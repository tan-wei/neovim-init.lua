---@type LazyPluginSpec
local M = {
  "nvim-treesitter/nvim-treesitter-textobjects",
  branch = "main",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  move = {
    set_jumps = true,
  },
}

return M
