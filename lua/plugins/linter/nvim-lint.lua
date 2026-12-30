---@type LazyPluginSpec
local M = {
  "mfussenegger/nvim-lint",
  event = { "BufReadPost", "BufNewFile" },
}

local project_config = require "util.project_config"
local default_linters = project_config.default "linters"

local commitlint_configs = {
  ".commitlintrc",
  ".commitlintrc.json",
  ".commitlintrc.yaml",
  ".commitlintrc.yml",
  ".commitlintrc.js",
  ".commitlintrc.cjs",
  ".commitlintrc.mjs",
  ".commitlintrc.ts",
  ".commitlintrc.cts",
  "commitlint.config.js",
  "commitlint.config.cjs",
  "commitlint.config.mjs",
  "commitlint.config.ts",
  "commitlint.config.cts",
}

local function is_github_workflow(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" then
    return false
  end
  local normalized = vim.fs.normalize(name)
  return normalized:match "/%.github/workflows/[^/]+%.ya?ml$" ~= nil
end

local function has_commitlint_config(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  local path = name ~= "" and name or vim.uv.cwd()
  if not path or path == "" then
    return false
  end
  return vim.fs.root(path, commitlint_configs) ~= nil
end

local lint_specs = {
  actionlint = {
    executable = "actionlint",
    filetypes = { "yaml", "yaml.ghaction" },
    enabled = default_linters.actionlint,
    condition = is_github_workflow,
  },
  clangtidy = {
    executable = "clang-tidy",
    filetypes = { "c", "cpp" },
    enabled = default_linters.clangtidy,
  },
  cmakelint = {
    executable = "cmakelint",
    filetypes = { "cmake" },
    enabled = default_linters.cmakelint,
  },
  commitlint = {
    executable = "commitlint",
    filetypes = { "gitcommit" },
    enabled = default_linters.commitlint,
    condition = has_commitlint_config,
  },
  cppcheck = {
    executable = "cppcheck",
    filetypes = { "c", "cpp" },
    enabled = default_linters.cppcheck,
  },
  cpplint = {
    executable = "cpplint",
    filetypes = { "c", "cpp" },
    enabled = default_linters.cpplint,
  },
  dotenv_linter = {
    executable = "dotenv-linter",
    filetypes = { "env", "dotenv" },
    enabled = default_linters.dotenv_linter,
  },
  golangcilint = {
    executable = "golangci-lint",
    filetypes = { "go" },
    enabled = default_linters.golangcilint,
  },
  hadolint = {
    executable = "hadolint",
    filetypes = { "dockerfile" },
    enabled = default_linters.hadolint,
  },
  ["markdownlint-cli2"] = {
    config_key = "markdownlint_cli2",
    executable = "markdownlint-cli2",
    filetypes = { "markdown" },
    enabled = default_linters.markdownlint_cli2,
  },
  rubocop = {
    executable = "rubocop",
    filetypes = { "ruby" },
    enabled = default_linters.rubocop,
  },
  yamllint = {
    executable = "yamllint",
    filetypes = { "yaml", "yaml.ghaction" },
    enabled = default_linters.yamllint,
  },
}

local function clear_disabled_diagnostics(lint, globally_enabled, bufnr, active_for_buf)
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(b) and vim.api.nvim_buf_is_loaded(b) then
      for linter_name in pairs(lint_specs) do
        if not globally_enabled[linter_name] then
          vim.diagnostic.reset(lint.get_namespace(linter_name), b)
        end
      end
    end
  end

  if bufnr and vim.api.nvim_buf_is_valid(bufnr) then
    for linter_name in pairs(lint_specs) do
      if globally_enabled[linter_name] and not active_for_buf[linter_name] then
        vim.diagnostic.reset(lint.get_namespace(linter_name), bufnr)
      end
    end
  end
end

local function get_project_linters()
  local ok_config_local, config_local = pcall(require, "config-local")

  if not ok_config_local or not config_local.lookup or not config_local.lookup() then
    return {}
  end

  local linters = project_config.get "linters"

  if type(linters) ~= "table" then
    return {}
  end

  return linters
end

local function build_linters_by_ft(bufnr)
  local provider = require "util.provider"
  local project_linters = get_project_linters()
  local linters_by_ft = {}
  local globally_enabled = {}
  local active_for_buf = {}

  for linter_name, spec in pairs(lint_specs) do
    local config_key = spec.config_key or linter_name
    local enabled = project_linters[config_key]

    if enabled == nil then
      -- Default: use spec.enabled (defaults to true) AND executable must exist
      enabled = (spec.enabled ~= false) and provider.executable_exist(spec.executable)
    else
      -- Project override: respect explicit setting AND executable must exist
      enabled = enabled and provider.executable_exist(spec.executable)
    end

    if enabled then
      globally_enabled[linter_name] = true
      local matches_buf = spec.condition == nil or spec.condition(bufnr)
      if matches_buf then
        active_for_buf[linter_name] = true
        for _, filetype in ipairs(spec.filetypes) do
          linters_by_ft[filetype] = linters_by_ft[filetype] or {}
          table.insert(linters_by_ft[filetype], linter_name)
        end
      end
    end
  end

  return linters_by_ft, globally_enabled, active_for_buf
end

local function refresh_linters(lint, bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local linters_by_ft, globally_enabled, active_for_buf = build_linters_by_ft(bufnr)

  lint.linters_by_ft = linters_by_ft
  clear_disabled_diagnostics(lint, globally_enabled, bufnr, active_for_buf)

  return linters_by_ft
end

M.config = function()
  local lint = require "lint"
  local task_progress = require "util.task_progress"

  refresh_linters(lint)

  vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost" }, {
    callback = function(args)
      refresh_linters(lint, args.buf)
      lint.try_lint()
      task_progress.watch_lint()
    end,
  })

  vim.api.nvim_create_autocmd("DirChangedPre", {
    callback = function()
      vim.g.linters = nil
    end,
  })

  vim.api.nvim_create_autocmd("User", {
    pattern = "ConfigLocalFinished",
    callback = function()
      refresh_linters(lint)
      lint.try_lint()
      task_progress.watch_lint()
    end,
  })
end

return M
