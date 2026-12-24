---@type LazyPluginSpec
local M = {
  "xieyonn/spinner.nvim",
  lazy = true,
}

-- Shared spinner framework kept lazy until loaded by async UI flows
-- (currently drives overseer task progress in lualine via util.overseer_progress).
-- Intentionally does NOT take over `LspProgress`, which is rendered by
-- `noice.nvim`'s bottom-right `mini` view.
M.opts = {
  pattern = "dots",
  initial_delay_ms = 250,
  cursor_spinner = {
    winblend = 60,
    zindex = 50,
    row = -1,
    col = 1,
  },
}

return M
