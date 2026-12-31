local compile_commands = require "util.compile_commands"

local noopfn = function() end

---@type vim.lsp.Config
local M = {
  enabled = require("util.provider").executable_exist "ccls",
  before_init = function(_, config)
    local ok, cmake = pcall(require, "cmake-tools")
    if ok then
      cmake.ccls_on_new_config(config)
    end

    local root_dir = config.root_dir
    if not root_dir or root_dir == "" then
      return
    end

    local configured_dir = config.init_options.compilationDatabaseDirectory
    -- Prevent from unwinded configurations
    if configured_dir and not configured_dir:find "%${" then
      configured_dir = vim.fs.abspath(configured_dir, { cwd = root_dir })
      if compile_commands.has_compile_commands(configured_dir) then
        config.init_options.compilationDatabaseDirectory = configured_dir
        return
      end
    end

    local compile_commands_dir = compile_commands.find_compile_commands_dir(root_dir)
    if compile_commands_dir then
      config.init_options.compilationDatabaseDirectory = compile_commands_dir
      return
    end

    config.init_options.compilationDatabaseDirectory = root_dir .. "/build"
  end,
  -- Disable capabilities that conflict with clangd
  -- (mirrors what ccls.nvim's disable_capabilities did in on_init)
  on_init = function(client)
    local sc = client.server_capabilities
    sc.completionProvider = false
    sc.documentFormattingProvider = false
    sc.documentRangeFormattingProvider = false
    sc.documentHighlightProvider = false
    sc.documentSymbolProvider = false
    sc.workspaceSymbolProvider = false
    sc.renameProvider = false
    sc.hoverProvider = false
    sc.signatureHelpProvider = false
    sc.codeActionProvider = false
    sc.declarationProvider = false
    sc.definitionProvider = false
    sc.implementationProvider = false
    sc.typeDefinitionProvider = false
    sc.referencesProvider = false
  end,
  -- Suppress diagnostics and -32600 ("not indexed") errors from ccls.
  -- (signatureHelp is already disabled via `sc.signatureHelpProvider = false` above.)
  -- Only wrap methods still present in `vim.lsp.handlers`: Neovim 0.11+ removed
  -- definition/references/implementation/typeDefinition/codeAction/codeLens from
  -- `vim.lsp.handlers`, so wrapping those with a nil fallback would drop responses.
  handlers = (function()
    local handlers = {
      ["textDocument/publishDiagnostics"] = noopfn,
    }

    local wrapped_methods = {
      "callHierarchy/incomingCalls",
      "callHierarchy/outgoingCalls",
    }

    for _, method in ipairs(wrapped_methods) do
      local default_handler = vim.lsp.handlers[method]
      if default_handler then
        handlers[method] = function(err, result, ctx, config)
          if err and err.code == -32600 then
            return -- silently ignore "not indexed"
          end
          return default_handler(err, result, ctx, config)
        end
      end
    end

    return handlers
  end)(),
  init_options = {
    index = {
      threads = require("util.os").get_parallel_job_count(4, 1),
    },
    cache = {
      directory = vim.fn.stdpath "cache" .. "/.ccls-cache",
    },
  },
}

return M
