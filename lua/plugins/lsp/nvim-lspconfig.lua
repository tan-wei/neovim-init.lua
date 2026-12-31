---@type LazyPluginSpec
local M = {
  "neovim/nvim-lspconfig",
  dependencies = {
    {
      "hrsh7th/cmp-nvim-lsp",
      cond = function()
        return vim.g.completion_engine ~= "blink"
      end,
    },
    {
      "saghen/blink.cmp",
      cond = function()
        return vim.g.completion_engine == "blink"
      end,
    },
  },
  event = { "BufReadPre", "BufNewFile" },
}

local servers = {
  "lua_ls",
  "cssls",
  "html",
  "ts_ls",
  "eslint",
  "basedpyright",
  "ruff",
  "bashls",
  "gopls",
  "dockerls",
  "jsonls",
  "yamlls",
  "clangd",
  "ccls",
  "ltex_plus",
  -- "rust_analyzer", -- rust-tools.nvim automatically sets up nvim-lspconfig for rust_analyzer
  "marksman",
  -- "cmake",
  "neocmake",
  "solargraph",
  "texlab",
  "tinymist",
  "tombi",
  "jqls",
  "just",
}

local function is_server_enabled(server, opts)
  return type(opts) ~= "table" or opts.enabled ~= false
end

M.config = function()
  local handlers = require "user.lsp.handlers"
  handlers.setup()

  for _, server in pairs(servers) do
    server = vim.split(server, "@")[1]

    local require_ok, conf_opts = pcall(require, "user.lsp.settings." .. server)
    if not require_ok then
      vim.notify("Server [" .. server .. "] is not available")
    elseif is_server_enabled(server, conf_opts) then
      -- Shared capabilities come from `vim.lsp.config("*", ...)` and shared
      -- attach behavior runs via the unified `LspAttach` autocmd in handlers.lua.
      if type(conf_opts) == "table" then
        local opts = vim.tbl_extend("force", {}, conf_opts)
        opts.enabled = nil
        if not vim.tbl_isempty(opts) then
          vim.lsp.config(server, opts)
        end
      end

      vim.lsp.enable(server)
    end
  end
end

return M
