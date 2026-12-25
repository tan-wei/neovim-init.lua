---@type LazyPluginSpec
local M = {
  "mfussenegger/nvim-lint",
  event = { "BufReadPost", "BufNewFile" },
}

local project_config = require "util.project_config"
local default_linters = project_config.default "linters"

local lint_specs = {
  clangtidy = {
    executable = "clang-tidy",
    filetypes = { "c", "cpp" },
    enabled = default_linters.clangtidy,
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
}

local function enabled_linter_set(linters_by_ft)
  local enabled = {}

  for _, linters in pairs(linters_by_ft) do
    for _, linter_name in ipairs(linters) do
      enabled[linter_name] = true
    end
  end

  return enabled
end

local function clear_disabled_diagnostics(lint, linters_by_ft)
  local enabled = enabled_linter_set(linters_by_ft)

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_is_loaded(bufnr) then
      for linter_name in pairs(lint_specs) do
        if not enabled[linter_name] then
          vim.diagnostic.reset(lint.get_namespace(linter_name), bufnr)
        end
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

local function build_linters_by_ft()
  local provider = require "util.provider"
  local project_linters = get_project_linters()
  local linters_by_ft = {}

  for linter_name, spec in pairs(lint_specs) do
    local enabled = project_linters[linter_name]

    if enabled == nil then
      -- Default: use spec.enabled (defaults to true) AND executable must exist
      enabled = (spec.enabled ~= false) and provider.executable_exist(spec.executable)
    else
      -- Project override: respect explicit setting AND executable must exist
      enabled = enabled and provider.executable_exist(spec.executable)
    end

    if enabled then
      for _, filetype in ipairs(spec.filetypes) do
        linters_by_ft[filetype] = linters_by_ft[filetype] or {}
        table.insert(linters_by_ft[filetype], linter_name)
      end
    end
  end

  return linters_by_ft
end

local function refresh_linters(lint)
  local linters_by_ft = build_linters_by_ft()

  lint.linters_by_ft = linters_by_ft
  clear_disabled_diagnostics(lint, linters_by_ft)

  return linters_by_ft
end

M.config = function()
  local lint = require "lint"
  local task_progress = require "util.task_progress"

  refresh_linters(lint)

  vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost" }, {
    callback = function()
      refresh_linters(lint)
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
