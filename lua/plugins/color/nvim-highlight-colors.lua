---@type LazyPluginSpec
local M = {
  "brenoprata10/nvim-highlight-colors",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  exclude_filetypes = require("util.filetypes").ui_exclude(),
  exclude_buftypes = {
    "nofile",
    "prompt",
    "popup",
    "terminal",
    "quickfix",
  },
}

return M
