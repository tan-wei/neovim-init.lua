---@type vim.lsp.Config
local M = {
  settings = {
    exportPdf = "onSave",
    formatterMode = "typstyle",
    semanticTokens = "enable",
    lint = {
      enabled = true,
    },
  },
}

return M
