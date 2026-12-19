---@type LazyPluginSpec
local M = {
  "Thiago4532/mdmath.nvim",
  enabled = require("util.os").is_linux() or require("util.os").is_macos(),
  cond = function()
    return require("util.provider").kitty_graphics_support()
  end,
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  ft = { "markdown" },
  cmd = { "MdMath" },
}

M.opts = {}

return M
