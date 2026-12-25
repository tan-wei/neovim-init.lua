---@type LazyPluginSpec
local M = {
  "xieyonn/spinner.nvim",
  event = "LspAttach",
}

-- Shared spinner framework driving:
-- - `overseer` task progress in lualine (util.overseer_progress)
-- - CMake generate/kits, CTest discovery, `:MdToPdf`, VimTeX, and `nvim-lint` (util.task_progress)
-- - Slow interactive `LspRequest` cursor spinner (`arc` pattern, > 250ms only).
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

M.config = function(_, opts)
  local spinner = require "spinner"
  spinner.setup(opts)

  spinner.config("lsp_request", {
    kind = "cursor",
    pattern = "arc",
    initial_delay_ms = 250,
    ttl_ms = 10000,
    attach = {
      lsp = {
        request = {
          "textDocument/hover",
          "textDocument/definition",
          "textDocument/declaration",
          "textDocument/typeDefinition",
          "textDocument/implementation",
          "textDocument/references",
        },
      },
    },
  })
end

return M
