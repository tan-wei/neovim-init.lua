---@type vim.lsp.Config
local M = {
  -- Loaded by `lua/plugins/rust/rustaceanvim.lua` (not enabled via nvim-lspconfig
  -- to avoid starting a duplicate rust-analyzer client).
  settings = {
    ["rust-analyzer"] = {
      diagnostics = {
        enable = true,
      },
      checkOnSave = true,
      check = {
        command = "check",
        allTargets = true,
      },
      hover = {
        actions = {
          enable = true,
          gotoTypeDef = true,
          implementations = true,
          references = true,
          run = true,
        },
      },
      runnables = {
        command = "cargo",
      },
      lens = {
        enable = true,
        implementations = {
          enable = true,
        },
        references = {
          enable = true,
        },
        methodReferences = {
          enable = true,
        },
      },
      semanticTokens = {
        enable = true,
      },
    },
  },
}

return M
