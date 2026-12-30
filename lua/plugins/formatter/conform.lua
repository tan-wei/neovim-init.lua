---@type LazyPluginSpec
local M = {
  "stevearc/conform.nvim",
  event = { "BufReadPost", "BufNewFile" },
  cmd = "ConformInfo",
}

M.init = function()
  vim.api.nvim_create_user_command("FormatDisable", function(args)
    if args.bang then
      -- FormatDisable! will disable formatting just for this buffer
      vim.b.disable_autoformat = true
      vim.notify("Disabled format on save for this buffer", vim.log.levels.INFO, { title = "Conform" })
    else
      vim.g.disable_autoformat = true
      vim.notify("Disabled format on save globally", vim.log.levels.INFO, { title = "Conform" })
    end
  end, {
    desc = "Disable autoformat-on-save",
    bang = true,
  })
  vim.api.nvim_create_user_command("FormatEnable", function()
    vim.b.disable_autoformat = false
    vim.g.disable_autoformat = false

    vim.notify("Re-enabled format on save", vim.log.levels.INFO, { title = "Conform" })
  end, {
    desc = "Re-enable autoformat-on-save",
  })
end

M.config = function()
  local project_config = require "util.project_config"
  local has_schemat = require("util.provider").executable_exist "schemat"
  local prettier = { "prettierd", "prettier", stop_after_first = true }
  local formatters_by_ft = {
    lua = { "stylua" },
    python = { "ruff_organize_imports", "ruff_format" },
    go = { "goimports", "gofumpt" },
    ruby = { "rubocop" },
    javascript = prettier,
    javascriptreact = prettier,
    typescript = prettier,
    typescriptreact = prettier,
    html = prettier,
    css = prettier,
    scss = prettier,
    less = prettier,
    yaml = prettier,
    markdown = prettier,
    jsonc = prettier,
    rust = { "rustfmt" },
    c = { "clang_format" },
    cpp = { "clang_format" },
    sh = { "shfmt" },
    bash = { "shfmt" },
    toml = { "taplo" },
    cmake = { "cmake_format" },
    json = { "jq" },
    just = { "just" },
    tex = { "tex-fmt" },
    plaintex = { "tex-fmt" },
    bib = { "tex-fmt" },
    typst = { "typstyle" },
    -- ["*"] = { "codespell" },
    ["_"] = { "trim_whitespace" },
  }
  local formatters = {}

  if has_schemat then
    formatters_by_ft.scheme = { "schemat" }
    formatters.schemat = {
      command = "schemat",
      stdin = true,
      exit_codes = { 0 },
      inherit = true,
    }
  end

  if require("util.provider").executable_exist "hurlfmt" then
    formatters_by_ft.hurl = { "hurlfmt" }
  end

  local skip_autoformat_ft = {
    gitcommit = true,
    gitrebase = true,
    jjdescription = true,
  }

  require("conform").setup {
    formatters_by_ft = formatters_by_ft,
    format_after_save = function(bufnr)
      if
        project_config.get "disable_autoformat"
        or vim.b[bufnr].disable_autoformat
        or skip_autoformat_ft[vim.bo[bufnr].filetype]
      then
        return
      end
      return { timeout_ms = 1000, lsp_format = "fallback" }
    end,
    -- format_after_save = {
    -- lsp_fallback = true,
    -- },
    log_level = vim.log.levels.ERROR,
    notify_on_error = true,
    formatters = formatters,
  }
end

return M
