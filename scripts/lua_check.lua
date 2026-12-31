-- Run lua-language-server static analysis against this repository using a
-- self-contained config (keeping interactive lazydev.nvim settings untouched).
local function normalize_path(path)
  return (path:gsub("\\", "/"))
end

local function script_path()
  local source = debug.getinfo(1, "S").source
  if source:sub(1, 1) == "@" then
    return source:sub(2)
  end
  error "Unable to determine script path"
end

local repo_root = normalize_path(vim.fn.fnamemodify(script_path(), ":p:h:h"))

local function resolve_lua_ls()
  if vim.fn.executable "lua-language-server" == 1 then
    return "lua-language-server"
  end

  local mason_bin = vim.fs.joinpath(
    vim.fn.stdpath "data",
    "mason",
    "bin",
    vim.fn.has "win32" == 1 and "lua-language-server.cmd" or "lua-language-server"
  )
  if vim.fn.executable(mason_bin) == 1 then
    return mason_bin
  end

  return nil
end

local lua_ls = resolve_lua_ls()
if not lua_ls then
  io.stderr:write "lua-check: lua-language-server not found on PATH or in Mason bin\n"
  os.exit(1)
end

local tmp_dir = vim.fn.tempname()
vim.fn.mkdir(tmp_dir, "p")

local function cleanup()
  pcall(vim.fn.delete, tmp_dir, "rf")
end

local config_path = vim.fs.joinpath(tmp_dir, "luarc.json")
local log_dir = vim.fs.joinpath(tmp_dir, "log")
local meta_dir = vim.fs.joinpath(tmp_dir, "meta")
local out_path = vim.fs.joinpath(tmp_dir, "check.json")
vim.fn.mkdir(log_dir, "p")
vim.fn.mkdir(meta_dir, "p")

local luarc = {
  ["runtime.version"] = "LuaJIT",
  ["runtime.path"] = { "lua/?.lua", "lua/?/init.lua" },
  ["diagnostics.globals"] = { "vim", "jit", "Snacks" },
  ["workspace.checkThirdParty"] = false,
  ["workspace.library"] = { normalize_path(vim.fs.joinpath(vim.env.VIMRUNTIME, "lua")) },
  ["workspace.ignoreDir"] = { "templates", ".git", ".jj", ".vscode", ".ci-cache" },
  ["diagnostics.disable"] = {
    -- Expected when checking config standalone without lazy-installed plugins
    "different-requires",
    "undefined-doc-name",
    "undefined-doc-param",
    "missing-fields",
    "inject-field",
    "assign-type-mismatch",
    "param-type-mismatch",
    "return-type-mismatch",
    "need-check-nil",
    "cast-local-type",
    "undefined-field",
    -- Expected in test harnesses (monkey-patching vim.* APIs) and across Neovim versions
    "duplicate-set-field",
    "invisible",
    "deprecated",
  },
}

vim.fn.writefile({ vim.json.encode(luarc) }, config_path)

local res = vim
  .system({
    lua_ls,
    "--check",
    repo_root,
    "--configpath=" .. config_path,
    "--checklevel=Warning",
    "--logpath=" .. log_dir,
    "--metapath=" .. meta_dir,
    "--check_out_path=" .. out_path,
  }, { text = true })
  :wait()

if res.code ~= 0 then
  io.stderr:write(string.format("lua-check: lua-language-server exited with code %d\n", res.code))
  if res.stderr and res.stderr ~= "" then
    io.stderr:write(res.stderr .. "\n")
  end
  cleanup()
  os.exit(res.code)
end

if vim.uv.fs_stat(out_path) == nil then
  io.stdout:write "lua-check: 0 diagnostics found.\n"
  cleanup()
  os.exit(0)
end

local raw = table.concat(vim.fn.readfile(out_path), "\n")
local ok, report = pcall(vim.json.decode, raw)
if not ok or type(report) ~= "table" then
  io.stderr:write("lua-check: failed to parse report JSON: " .. tostring(report) .. "\n")
  cleanup()
  os.exit(1)
end

local findings = {}
local severity_label = { [1] = "ERROR", [2] = "WARN", [3] = "INFO", [4] = "HINT" }

for uri, diagnostics in pairs(report) do
  local path = vim.uri_to_fname(uri)
  local rel = vim.fs.relpath(repo_root, normalize_path(path)) or path
  for _, diag in ipairs(diagnostics) do
    local line = (diag.range and diag.range.start and diag.range.start.line or 0) + 1
    local col = (diag.range and diag.range.start and diag.range.start.character or 0) + 1
    table.insert(findings, {
      file = rel,
      line = line,
      col = col,
      sev = severity_label[diag.severity] or tostring(diag.severity),
      code = diag.code or "unknown",
      msg = (diag.message or ""):gsub("\r?\n", " "),
    })
  end
end

table.sort(findings, function(a, b)
  if a.file ~= b.file then
    return a.file < b.file
  end
  if a.line ~= b.line then
    return a.line < b.line
  end
  return a.col < b.col
end)

cleanup()

if #findings > 0 then
  io.stderr:write(string.format("lua-check: found %d diagnostic(s):\n", #findings))
  for _, item in ipairs(findings) do
    io.stderr:write(
      string.format("  %s:%d:%d [%s] (%s) %s\n", item.file, item.line, item.col, item.sev, item.code, item.msg)
    )
  end
  os.exit(1)
end

io.stdout:write "lua-check: 0 diagnostics found.\n"
