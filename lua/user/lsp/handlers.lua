---@class UserLspHandlers
---@field capabilities table<string, any>
---@field setup fun()
---@field goto_definition fun()
---@field on_attach fun(client: vim.lsp.Client, bufnr: integer)

---@type UserLspHandlers
local M = {}

if vim.g.completion_engine == "blink" then
  M.capabilities = require("blink.cmp").get_lsp_capabilities {
    textDocument = {
      completion = { completionItem = { snippetSupport = true } },
      foldingRange = {
        dynamicRegistration = false,
        lineFoldingOnly = true,
      },
    },
  }
else
  local cmp_nvim_lsp = require "cmp_nvim_lsp"
  M.capabilities = cmp_nvim_lsp.default_capabilities()
  M.capabilities.textDocument.completion.completionItem.snippetSupport = true
  M.capabilities.textDocument.foldingRange = {
    dynamicRegistration = false,
    lineFoldingOnly = true,
  }
end

if require("user.profile").is_plugin_active "nvim-file-operations" then
  -- Declare standard LSP workspace.fileOperations capabilities statically so
  -- loading nvim-lspconfig on BufReadPre does not eagerly pull in
  -- nvim-file-operations (and nvim-tree) ahead of LspAttach.
  M.capabilities = vim.tbl_deep_extend("force", M.capabilities, {
    workspace = {
      fileOperations = {
        willRename = true,
        didRename = true,
        willCreate = true,
        didCreate = true,
        willDelete = true,
        didDelete = true,
      },
    },
  })
end

M.goto_definition = function()
  vim.lsp.buf.definition {
    on_list = function(options)
      local items = options.items or {}
      if #items == 0 then
        return
      end

      local first = items[1]
      for index = 2, #items do
        if items[index].lnum ~= first.lnum or items[index].filename ~= first.filename then
          return require("fzf-lua").lsp_definitions()
        end
      end

      local line = math.max((first.lnum or 1) - 1, 0)
      local col = math.max((first.col or 1) - 1, 0)
      local uri = (vim.uri and vim.uri.from_fname or vim.uri_from_fname)(first.filename)
      vim.lsp.util.show_document({
        uri = uri,
        range = {
          start = { line = line, character = col },
          ["end"] = { line = line, character = col },
        },
      }, "utf-8", { focus = true })
    end,
  }
end

local setup_done = false

local inlay_hint_servers = {
  basedpyright = true,
  clangd = true,
  gopls = true,
  lua_ls = true,
  ["rust-analyzer"] = true,
  ts_ls = true,
}

M.setup = function()
  if setup_done then
    return
  end
  setup_done = true

  require("user.lsp.semantic_tokens").setup()

  -- Apply shared LSP client capabilities globally via Neovim 0.11+ wildcard
  -- config so all servers (including rustaceanvim) inherit them automatically.
  vim.lsp.config("*", {
    capabilities = M.capabilities,
  })

  local config = {
    virtual_text = false, -- disable virtual text
    signs = {
      text = {
        [vim.diagnostic.severity.ERROR] = "",
        [vim.diagnostic.severity.WARN] = "",
        [vim.diagnostic.severity.HINT] = "",
        [vim.diagnostic.severity.INFO] = "",
      },
    },
    update_in_insert = true,
    underline = true,
    severity_sort = true,
    float = {
      focusable = true,
      style = "minimal",
      source = "always",
      header = "",
      prefix = "",
    },
  }

  vim.diagnostic.config(config)

  -- Single unified LspAttach hook for all servers (nvim-lspconfig and
  -- standalone starters like rustaceanvim), avoiding per-server on_attach
  -- chaining boilerplate.
  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
    desc = "Attach shared LSP keymaps, inlay hints, codelens, and linked editing range",
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if client then
        M.on_attach(client, args.buf)
      end
    end,
  })
end

M.on_attach = function(client, bufnr)
  local compile_commands
  if client.name == "clangd" or client.name == "ccls" then
    compile_commands = require "util.compile_commands"
    compile_commands.attach(client)
  end

  if client.name == "ts_ls" or client.name == "lua_ls" then
    client.server_capabilities.documentFormattingProvider = false
  end

  if inlay_hint_servers[client.name] and client:supports_method("textDocument/inlayHint", bufnr) then
    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
  end

  if client.name == "ccls" then
    compile_commands.enable_ccls_codelens(client, bufnr)
  elseif client:supports_method("textDocument/codeLens", bufnr) then
    -- Enable at buffer scope only (avoid `{ client_id, bufnr }` which trips
    -- Neovim 0.14's `_capability.enable` detach assertion).
    vim.lsp.codelens.enable(true, { bufnr = bufnr })
  end

  if
    vim.lsp.linked_editing_range
    and type(vim.lsp.linked_editing_range.enable) == "function"
    and client:supports_method("textDocument/linkedEditingRange", bufnr)
  then
    vim.lsp.linked_editing_range.enable(true, { bufnr = bufnr })
  end

  require("user.keymap.registry").apply_buffer("lsp", bufnr)

  local status_navbuddy_ok, navbuddy = pcall(require, "nvim-navbuddy")
  if status_navbuddy_ok then
    navbuddy.attach(client, bufnr)
  end

  if client:supports_method("workspace/diagnostic", bufnr) then
    vim.lsp.buf.workspace_diagnostics { client_id = client.id }
  else
    vim.defer_fn(function()
      if not vim.lsp.get_client_by_id(client.id) then
        return
      end
      local ok, workspace_diagnostics = pcall(require, "util.workspace_diagnostics")
      if ok then
        pcall(workspace_diagnostics.populate_workspace_diagnostics, client, bufnr)
      end
    end, 300)
  end
end

return M
