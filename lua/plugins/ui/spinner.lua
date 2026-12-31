---@type LazyPluginSpec
local M = {
  "xieyonn/spinner.nvim",
  event = "LspAttach",
}

-- Shared spinner framework driving:
-- - `overseer` task progress in lualine (util.overseer_progress)
-- - CMake generate/kits, CTest discovery, `nvim-justice`, `:MdToPdf`, VimTeX, and `nvim-lint` (util.task_progress)
-- - Cursor `arc` spinner while LSP is busy (`LspProgress` or slow `LspRequest` > 250ms).
-- `noice.nvim`'s bottom-right `mini` view continues rendering detailed `LspProgress` text alongside it.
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

  spinner.config("lsp_busy", {
    kind = "cursor",
    pattern = "arc",
    initial_delay_ms = 250,
    ttl_ms = 120000,
    attach = {
      lsp = {
        progress = true,
        request = {
          "textDocument/hover",
          "textDocument/definition",
          "textDocument/declaration",
          "textDocument/typeDefinition",
          "textDocument/implementation",
          "textDocument/references",
          "textDocument/prepareRename",
          "textDocument/rename",
        },
      },
    },
  })
end

return M
