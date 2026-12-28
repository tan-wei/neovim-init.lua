---@type LazyPluginSpec
local M = {
  "mcauley-penney/visual-whitespace.nvim",
  event = "ModeChanged *:[vV\22]",
}

M.opts = {
  enabled = true,
  highlight = { link = "Visual", default = true },
  match_types = {
    space = true,
    tab = true,
    nbsp = true,
    lead = true,
    trail = true,
  },
  list_chars = {
    space = "·",
    tab = "↦",
    nbsp = "␣",
    lead = "‹",
    trail = "›",
  },
  fileformat_chars = {
    unix = "↲",
    mac = "←",
    dos = "↙",
  },
  ignore = {
    filetypes = require("util.filetypes").ui_exclude { "nofile" },
    buftypes = {
      "nofile",
      "prompt",
      "popup",
      "terminal",
      "quickfix",
    },
  },
}

return M
