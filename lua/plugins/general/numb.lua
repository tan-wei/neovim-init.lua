---@type LazyPluginSpec
local M = {
  "nacro90/numb.nvim",
  -- Disabled in favor of `mini.cmdline` autopeek (floating window preview for
  -- both single-line and multi-line ranges without scrolling the main window).
  enabled = false,
  event = { "CmdlineChanged" },
}

M.opts = {
  show_numbers = true,
  show_cursorline = true,
  hide_relativenumbers = true,
  number_only = false,
  centered_peeking = true,
}

return M
