---@type LazyPluginSpec
local M = {
  "xieyonn/spinner.nvim",
  lazy = true,
}

-- Shared spinner framework kept lazy until wired into specific async flows.
-- Intentionally does NOT take over `LspProgress`, which is rendered by
-- `noice.nvim`'s bottom-right `mini` view.
-- TODO: Wire into future async indicators as needed (e.g. slow `LspRequest`
-- cursor spinner, `:MdToPdf` export, running `nvim-lint`, or AI tasks).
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
