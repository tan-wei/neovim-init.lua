---@type vim.lsp.Config
local M = {
  settings = {
    texlab = {
      -- Let VimTeX handle continuous compilation and SyncTeX viewer integration.
      build = {
        onSave = false,
        forwardSearchAfter = false,
      },
      chktex = {
        onOpenAndSave = true,
        onEdit = false,
      },
      diagnosticsDelay = 300,
      latexFormatter = "tex-fmt",
      bibtexFormatter = "tex-fmt",
    },
  },
}

return M
