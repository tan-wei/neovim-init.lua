---@type LazyPluginSpec
local M = {
  "ravsii/nvim-dap-envfile",
  lazy = true,
  opts = {
    -- Keep project .env scoped to the debugged process (`config.env`) instead
    -- of mutating Neovim's global `vim.env` across sessions.
    use_neovim_env = false,
  },
}

return M
