---@type vim.lsp.Config
local M = {
  settings = {
    Lua = {
      runtime = {
        version = "LuaJIT",
      },
      workspace = {
        checkThirdParty = false,
      },
      diagnostics = {
        disable = { "missing-fields" },
      },
      hint = {
        enable = true,
        setType = true,
      },
      codeLens = {
        enable = true,
      },
    },
  },
}

return M
