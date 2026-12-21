---@type LazyPluginSpec
local M = {
  "ph1losof/ecolog2.nvim",
  main = "ecolog",
  build = function()
    if vim.fn.executable "ecolog-lsp" == 1 or vim.fn.executable "cargo" ~= 1 then
      return
    end

    local result = vim.system({ "cargo", "install", "ecolog-lsp" }, { text = true }):wait()
    if result.code ~= 0 then
      local details = result.stderr ~= "" and result.stderr or result.stdout
      error("cargo install ecolog-lsp failed: " .. (details ~= "" and details or ("exit code " .. result.code)))
    end
  end,
  event = { "BufReadPre", "BufNewFile" },
  cmd = "Ecolog",
}

local function source_priority(var)
  local source = var.source or ""
  if source == "System Environment" then
    return 3
  end
  if source:match "^Remote" then
    return 2
  end
  return 1
end

M.opts = {
  vim_env = false,
  lsp = {
    backend = "auto",
    filetypes = {
      "bash",
      "c",
      "cpp",
      "cs",
      "dotenv",
      "elixir",
      "env",
      "go",
      "java",
      "javascript",
      "javascriptreact",
      "kotlin",
      "lua",
      "php",
      "python",
      "ruby",
      "rust",
      "sh",
      "typescript",
      "typescriptreact",
      "zig",
      "zsh",
    },
    sources = {
      defaults = {
        shell = false,
        file = true,
        remote = false,
      },
    },
    init_options = {
      sources = {
        defaults = {
          shell = false,
          file = true,
          remote = false,
        },
      },
    },
  },
  picker = {
    backend = "fzf",
  },
  statusline = {
    hidden_mode = true,
  },
  sort_var_fn = function(a, b)
    local pa = source_priority(a)
    local pb = source_priority(b)
    if pa ~= pb then
      return pa < pb
    end
    return a.name < b.name
  end,
}

M.config = function(_, opts)
  if vim.fn.executable "ecolog-lsp" ~= 1 then
    if #vim.api.nvim_list_uis() > 0 then
      vim.defer_fn(function()
        vim.notify(
          "ecolog-lsp not found in PATH. Run :Lazy build ecolog2.nvim or `cargo install ecolog-lsp`.",
          vim.log.levels.WARN,
          { title = "ecolog2.nvim" }
        )
      end, 500)
    end
    return
  end

  local ecolog = require "ecolog"
  ecolog.setup(opts)

  local env_filetypes = {
    dotenv = true,
    env = true,
  }

  local function scope_ecolog_rename(client)
    if not client or client._ecolog_rename_scoped then
      return
    end

    client._ecolog_rename_scoped = true
    local orig_supports_method = client.supports_method
    client.supports_method = function(self, method, bufnr)
      if method == "textDocument/rename" or method == "textDocument/prepareRename" then
        local target_buf = bufnr and vim._resolve_bufnr(bufnr) or vim.api.nvim_get_current_buf()
        if vim.api.nvim_buf_is_valid(target_buf) and not env_filetypes[vim.bo[target_buf].filetype] then
          return false
        end
      end
      return orig_supports_method(self, method, bufnr)
    end
  end

  ecolog.hooks().register("on_lsp_attach", function(ctx)
    if ctx and ctx.client then
      scope_ecolog_rename(ctx.client)
    end
    if ctx and ctx.bufnr then
      require("user.keymap.registry").apply_buffer("lsp", ctx.bufnr)
    end
  end)
end

return M
