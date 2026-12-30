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
    local opts = {
      on_attach = handlers.on_attach,
      capabilities = handlers.capabilities,
    }

    server = vim.split(server, "@")[1]

    local require_ok, conf_opts = pcall(require, "user.lsp.settings." .. server)
    if require_ok and type(conf_opts) == "table" then
      local server_on_attach = conf_opts.on_attach
      local server_capabilities = conf_opts.capabilities

      -- Let server-specific settings take precedence while chaining shared
      -- `on_attach` and deep-merging shared `capabilities`.
      opts = vim.tbl_deep_extend("force", opts, conf_opts)

      if type(server_capabilities) == "table" then
        opts.capabilities = vim.tbl_deep_extend("force", handlers.capabilities, server_capabilities)
      else
        opts.capabilities = handlers.capabilities
      end

      if type(server_on_attach) == "function" then
        opts.on_attach = function(client, bufnr)
          handlers.on_attach(client, bufnr)
          server_on_attach(client, bufnr)
        end
      else
        opts.on_attach = handlers.on_attach
      end
    elseif not require_ok then
      vim.notify("Server [" .. server .. "] is not available")
    end

    if is_server_enabled(server, opts) then
      opts.enabled = nil

      vim.lsp.config(server, opts)
      vim.lsp.enable(server)
    end
  end
end

return M
