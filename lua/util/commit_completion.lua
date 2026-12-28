---@module "blink.cmp"

local CACHE_TTL_MS = 60 * 1000
local DEFAULT_LOG_LIMIT = 300

local STANDARD_TYPES = {
  { name = "feat", doc = "A new feature for the user." },
  { name = "fix", doc = "A bug fix." },
  { name = "docs", doc = "Documentation only changes." },
  { name = "style", doc = "Formatting, whitespace, or code style changes." },
  { name = "refactor", doc = "A code change that neither fixes a bug nor adds a feature." },
  { name = "perf", doc = "A code change that improves performance." },
  { name = "test", doc = "Adding missing tests or correcting existing tests." },
  { name = "build", doc = "Changes that affect the build system or external dependencies." },
  { name = "ci", doc = "Changes to CI configuration files and scripts." },
  { name = "chore", doc = "Other changes that do not modify src or test files." },
  { name = "revert", doc = "Reverts a previous commit." },
}

local STANDARD_DOC = {}
for _, item in ipairs(STANDARD_TYPES) do
  STANDARD_DOC[item.name] = item.doc
end

---@type table<string, { fetched_at: integer, loading: boolean, waiters: fun(entry: table)[], types: table<string, integer>, scopes: table<string, integer>, scopes_by_type: table<string, table<string, integer>> }>
local repo_cache = {}

---@param bufnr integer
---@return string?
local function resolve_repo_root(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name ~= "" then
    local normalized = vim.fs.normalize(name)
    -- Handle `.git/COMMIT_EDITMSG`, `.git/worktrees/<name>/COMMIT_EDITMSG`, etc.
    local before_git = normalized:match "^(.-)/%.git/"
    if before_git and before_git ~= "" then
      return before_git
    end
    local dir = vim.fs.dirname(normalized)
    local root = vim.fs.root(dir, { ".git", ".jj" })
    if root then
      return root
    end
  end
  local cwd = vim.fn.getcwd()
  return vim.fs.root(cwd, { ".git", ".jj" }) or cwd
end

---@param stdout string
---@return table<string, integer>, table<string, integer>, table<string, table<string, integer>>
local function parse_subjects(stdout)
  local types = {}
  local scopes = {}
  local scopes_by_type = {}

  for line in stdout:gmatch "[^\r\n]+" do
    local t, s = line:match "^([%a][%w_%-]+)%(([^)%s][^)]*)%)!?:"
    if t then
      s = vim.trim(s)
      types[t] = (types[t] or 0) + 1
      if s ~= "" then
        scopes[s] = (scopes[s] or 0) + 1
        scopes_by_type[t] = scopes_by_type[t] or {}
        scopes_by_type[t][s] = (scopes_by_type[t][s] or 0) + 1
      end
    else
      local t_only = line:match "^([%a][%w_%-]+)!?:"
      if t_only then
        types[t_only] = (types[t_only] or 0) + 1
      end
    end
  end

  return types, scopes, scopes_by_type
end

---@param root string
---@param limit integer
---@param cb fun(entry: table)
local function get_repo_history(root, limit, cb)
  local now = vim.uv.now()
  local entry = repo_cache[root]
  if entry and not entry.loading and (now - entry.fetched_at) < CACHE_TTL_MS then
    cb(entry)
    return
  end

  if entry and entry.loading then
    entry.waiters[#entry.waiters + 1] = cb
    return
  end

  entry = {
    fetched_at = 0,
    loading = true,
    waiters = { cb },
    types = {},
    scopes = {},
    scopes_by_type = {},
  }
  repo_cache[root] = entry

  local function finish(stdout)
    local types, scopes, scopes_by_type = parse_subjects(stdout or "")
    entry.types = types
    entry.scopes = scopes
    entry.scopes_by_type = scopes_by_type
    entry.fetched_at = vim.uv.now()
    entry.loading = false
    local waiters = entry.waiters
    entry.waiters = {}
    for _, waiter in ipairs(waiters) do
      waiter(entry)
    end
  end

  local has_git = vim.uv.fs_stat(vim.fs.joinpath(root, ".git")) ~= nil
  local has_jj = vim.uv.fs_stat(vim.fs.joinpath(root, ".jj")) ~= nil

  local provider = require "util.provider"
  local cmd
  if has_git and provider.executable_exist "git" then
    cmd = { "git", "-C", root, "log", "--no-merges", "--format=%s", "-n", tostring(limit) }
  elseif has_jj and provider.executable_exist "jj" then
    cmd = {
      "jj",
      "--repository",
      root,
      "log",
      "-r",
      "ancestors(@, " .. tostring(limit) .. ")",
      "--no-graph",
      "-T",
      'description.first_line() ++ "\\n"',
    }
  end

  if not cmd then
    finish ""
    return
  end

  vim.system(
    cmd,
    { text = true },
    vim.schedule_wrap(function(res)
      finish(res.code == 0 and res.stdout or "")
    end)
  )
end

---@param count integer
---@return string
local function freq_key(count)
  return string.format("%05d", math.max(0, 99999 - count))
end

---@param root string
---@param entry table
---@return blink.cmp.CompletionItem[]
local function build_type_items(root, entry)
  local kind = require("blink.cmp.types").CompletionItemKind.Class
  local repo_name = vim.fs.basename(root)
  local seen = {}
  local items = {}

  for name, count in pairs(entry.types) do
    seen[name] = true
    local doc_lines = {}
    if STANDARD_DOC[name] then
      doc_lines[#doc_lines + 1] = STANDARD_DOC[name]
    end
    doc_lines[#doc_lines + 1] = string.format("Used **%dx** in `%s`.", count, repo_name)
    items[#items + 1] = {
      label = name,
      insertText = name,
      kind = kind,
      sortText = "0_" .. freq_key(count) .. "_" .. name,
      documentation = {
        kind = "markdown",
        value = table.concat(doc_lines, "\n\n"),
      },
    }
  end

  for _, std in ipairs(STANDARD_TYPES) do
    if not seen[std.name] then
      items[#items + 1] = {
        label = std.name,
        insertText = std.name,
        kind = kind,
        sortText = "1_" .. std.name,
        documentation = {
          kind = "markdown",
          value = std.doc,
        },
      }
    end
  end

  return items
end

---@param root string
---@param entry table
---@param cur_type string
---@return blink.cmp.CompletionItem[]
local function build_scope_items(root, entry, cur_type)
  local kind = require("blink.cmp.types").CompletionItemKind.Value
  local repo_name = vim.fs.basename(root)
  local by_type = entry.scopes_by_type[cur_type] or {}
  local items = {}

  for scope, total in pairs(entry.scopes) do
    local type_count = by_type[scope] or 0
    local prefix = type_count > 0 and ("0_" .. freq_key(type_count)) or ("1_" .. freq_key(total))
    local doc = type_count > 0
        and string.format("Used **%dx** with `%s` (**%dx** total in `%s`).", type_count, cur_type, total, repo_name)
      or string.format("Used **%dx** in `%s`.", total, repo_name)
    items[#items + 1] = {
      label = scope,
      insertText = scope,
      kind = kind,
      sortText = prefix .. "_" .. scope,
      documentation = {
        kind = "markdown",
        value = doc,
      },
    }
  end

  return items
end

---@class UserCommitCompletionSource : blink.cmp.Source
local M = {}

function M.new(opts)
  local self = setmetatable({}, { __index = M })
  self.log_limit = (opts and opts.git_log_count) or DEFAULT_LOG_LIMIT
  return self
end

function M:get_trigger_characters()
  return { "(" }
end

function M:get_completions(context, callback)
  local row, col = context.cursor[1], context.cursor[2]
  local line_before = context.line:sub(1, col)

  if row > 1 then
    if not line_before:find "%s" then
      callback {
        is_incomplete_forward = false,
        is_incomplete_backward = false,
        items = {
          {
            label = "BREAKING CHANGE",
            insertText = "BREAKING CHANGE: ",
            kind = require("blink.cmp.types").CompletionItemKind.Keyword,
            documentation = {
              kind = "markdown",
              value = "Mark commit as introducing a breaking change.",
            },
          },
        },
      }
      return
    end
    callback { items = {} }
    return
  end

  local cur_type = line_before:match "^([%a][%w_%-]*)%([^)]*$"
  local completing_type = not cur_type and not line_before:find "[%s():]"
  if not cur_type and not completing_type then
    callback { items = {} }
    return
  end

  local root = resolve_repo_root(context.bufnr)
  if not root then
    callback { items = {} }
    return
  end

  get_repo_history(root, self.log_limit, function(entry)
    local items = cur_type and build_scope_items(root, entry, cur_type) or build_type_items(root, entry)
    callback {
      is_incomplete_forward = false,
      is_incomplete_backward = false,
      items = items,
    }
  end)
end

return M
