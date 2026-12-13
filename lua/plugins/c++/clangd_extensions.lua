---@type LazyPluginSpec
local M = {
  "https://git.sr.ht/~chinmay/clangd_extensions.nvim",
  ft = { "c", "cpp" },
  cmd = {
    "ClangdSwitchSourceHeader",
    "ClangdAST",
    "ClangdSymbolInfo",
    "ClangdTypeHierarchy",
    "ClangdMemoryUsage",
  },
}

-- NOTE: Default option is OK
M.config = true

return M
