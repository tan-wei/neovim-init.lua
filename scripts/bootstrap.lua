local treesitter_parsers = require "user.treesitter_parsers"
local mason_packages = require "user.mason_packages"

local M = {}

local repo_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local smoke_fixture_dir = vim.fs.joinpath(vim.fn.stdpath "cache", "bootstrap-smoke")

local ignored_smoke_errmsg_by_filetype = {
  -- Ignore the known markdown ftplugin churn until the plugin-side issue is fixed.
  markdown = {
    "^E31: No such mapping$",
  },
}

local function list_missing(expected, actual)
  local seen = {}
  for _, item in ipairs(actual) do
    seen[item] = true
  end

  local missing = {}
  for _, item in ipairs(expected) do
    if not seen[item] then
      table.insert(missing, item)
    end
  end

  table.sort(missing)
  return missing
end

local function map_mason_name(name)
  local ok_mlsp, mlsp = pcall(require, "mason-lspconfig")
  if ok_mlsp then
    local mappings = mlsp.get_mappings()
    local lspconfig_to_package = mappings.lspconfig_to_package or mappings.lspconfig_to_mason or {}
    name = lspconfig_to_package[name] or name
  end

  local ok_mdap, mdap = pcall(require, "mason-nvim-dap.mappings.source")
  if ok_mdap then
    name = mdap.nvim_dap_to_package[name] or name
  end

  return name
end

local function mason_ensure_installed()
  local ensure_installed = vim.deepcopy(mason_packages.lsp_servers)
  vim.list_extend(ensure_installed, mason_packages.tools)
  vim.list_extend(ensure_installed, mason_packages.dap_adapters)
  return ensure_installed
end

local function is_mason_platform_unsupported(pkg)
  local ok_compiler, compiler = pcall(require, "mason-core.installer.compiler")
  if ok_compiler and type(compiler.parse) == "function" then
    local parsed = compiler.parse(pkg.spec, {})
    return parsed:is_failure() and parsed:err_or_nil() == "PLATFORM_UNSUPPORTED"
  end

  if type(pkg.is_installable) == "function" then
    return not pkg:is_installable()
  end

  return false
end

local function refresh_mason_registry()
  local settings = require "mason.settings"
  local registry = require "mason-registry"
  local previous_refresh = settings.current.registry_cache.refresh

  settings.current.registry_cache.refresh = true
  local ok, result = registry.refresh()
  settings.current.registry_cache.refresh = previous_refresh

  if not ok then
    local detail = type(result) == "string" and result or vim.inspect(result)
    error("Mason registry refresh failed: " .. detail)
  end
end

local function write_smoke_fixture(path, lines)
  vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
  vim.fn.writefile(lines, path)
end

local function ensure_smoke_fixtures()
  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "bootstrap-smoke.rs"), {
    "fn main() {",
    '    println!("bootstrap smoke");',
    "}",
  })

  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "bootstrap-smoke.go"), {
    "package main",
    "",
    "func main() {}",
  })

  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "bootstrap-smoke.rb"), {
    "puts 'bootstrap smoke'",
  })
end

local function smoke_cases()
  ensure_smoke_fixtures()

  return {
    { path = vim.fs.joinpath(repo_root, "init.lua") },
    { path = vim.fs.joinpath(smoke_fixture_dir, "bootstrap-smoke.rs") },
    { path = vim.fs.joinpath(repo_root, "justfile") },
    { path = vim.fs.joinpath(smoke_fixture_dir, "bootstrap-smoke.go") },
    { path = vim.fs.joinpath(smoke_fixture_dir, "bootstrap-smoke.rb") },
    { path = vim.fs.joinpath(repo_root, "templates", "vim-template", "=template=.c") },
    { path = vim.fs.joinpath(repo_root, "templates", "vim-template", "=template=.cpp") },
    { path = vim.fs.joinpath(repo_root, "README.md") },
  }
end

local function should_ignore_smoke_errmsg(filetype, errmsg)
  local patterns = ignored_smoke_errmsg_by_filetype[filetype]
  if errmsg == "" or not patterns then
    return false
  end

  for _, pattern in ipairs(patterns) do
    if errmsg:match(pattern) then
      return true
    end
  end

  return false
end

local default_treesitter_timeout_ms = 900000

local function run_step(fn)
  local ok, err = xpcall(fn, debug.traceback)
  if not ok then
    if #vim.api.nvim_list_uis() == 0 then
      io.stderr:write(tostring(err) .. "\n")
      os.exit(1)
    end
    error(err)
  end
end

local function remove_path(path)
  local stat = vim.uv.fs_lstat(path)
  if not stat then
    return
  end

  if stat.type == "link" then
    if not vim.uv.fs_unlink(path) then
      if not vim.uv.fs_rmdir(path) then
        vim.fn.delete(path, "rf")
      end
    end
    return
  end

  vim.fn.delete(path, "rf")
end

local function repair_treesitter_query_links()
  local config = require "nvim-treesitter.config"
  local install_mod = require "nvim-treesitter.install"
  local parsers_mod = require "nvim-treesitter.parsers"
  local queries_root = config.get_install_dir "queries"
  if not queries_root or queries_root == "" then
    return
  end

  vim.fn.mkdir(queries_root, "p")
  local repaired = 0

  for _, lang in ipairs(treesitter_parsers) do
    local spec = parsers_mod[lang]
    local repo = type(spec) == "table" and spec.install_info or nil
    if type(spec) == "table" and spec.tier ~= 4 and not (repo and repo.queries) then
      local query_src = install_mod.get_package_path("runtime", "queries", lang)
      local src_stat = vim.uv.fs_stat(query_src)
      if src_stat and src_stat.type == "directory" then
        local query_dir = vim.fs.joinpath(queries_root, lang)
        local lstat = vim.uv.fs_lstat(query_dir)
        local valid = lstat ~= nil
          and vim.uv.fs_stat(query_dir) ~= nil
          and vim.uv.fs_realpath(query_dir) == vim.uv.fs_realpath(query_src)

        if not valid then
          remove_path(query_dir)
          if vim.uv.fs_symlink(query_src, query_dir, { dir = true, junction = true }) then
            repaired = repaired + 1
          end
        end
      end
    end
  end

  if repaired > 0 then
    print(string.format("Repaired %d treesitter query link(s)", repaired))
  end
end

function M.treesitter_sync(timeout_ms)
  run_step(function()
    local effective_timeout = timeout_ms
      or tonumber(vim.env.BOOTSTRAP_TREESITTER_TIMEOUT_MS)
      or default_treesitter_timeout_ms

    -- Clean stale parsers/queries/parser-info before install() so removed
    -- upstream languages never break :TSUpdate or waste time.
    local clean_mod = dofile(vim.fs.joinpath(repo_root, "scripts", "treesitter_clean.lua"))
    local clean_result, clean_err = clean_mod.clean()
    if not clean_result then
      error("Treesitter clean failed: " .. tostring(clean_err))
    end
    if #clean_result.errors > 0 then
      clean_mod.print_summary(clean_result)
      error("Treesitter clean encountered " .. tostring(#clean_result.errors) .. " error(s)")
    end
    if #clean_result.removed_languages > 0 or #clean_result.repaired_revisions > 0 then
      clean_mod.print_summary(clean_result)
    end

    local ts = require "nvim-treesitter"
    local parsers_mod = require "nvim-treesitter.parsers"
    local installable = {}
    for _, p in ipairs(treesitter_parsers) do
      local spec = parsers_mod[p]
      if spec and spec.tier ~= 4 and spec.install_info then
        table.insert(installable, p)
      end
    end

    if vim.env.BOOTSTRAP_FORCE_TREESITTER == "1" then
      local ok = ts.install(treesitter_parsers, {
        max_jobs = 8,
        summary = true,
        force = true,
      }):wait(effective_timeout)
      if not ok then
        error "nvim-treesitter install timed out or failed"
      end
    else
      local missing_parsers = list_missing(installable, ts.get_installed "parsers")
      if #missing_parsers > 0 then
        local ok_missing = ts.install(missing_parsers, {
          max_jobs = 8,
          summary = true,
          force = true,
        }):wait(effective_timeout)
        if not ok_missing then
          error "nvim-treesitter missing parser install timed out or failed"
        end
      end

      local ok_install = ts.install(treesitter_parsers, {
        max_jobs = 8,
        summary = true,
      }):wait(effective_timeout)
      if not ok_install then
        error "nvim-treesitter install timed out or failed"
      end

      local ok_update = ts.update(treesitter_parsers, {
        max_jobs = 8,
        summary = true,
      }):wait(effective_timeout)
      if not ok_update then
        error "nvim-treesitter update timed out or failed"
      end

      repair_treesitter_query_links()
    end

    -- nvim-treesitter's update() finishes before all parsers are actually
    -- compiled. Poll get_installed() until every configured parser shows up.
    local poll_timeout = effective_timeout / 1000

    local waited = 0
    while waited < poll_timeout do
      local installed = ts.get_installed "parsers"
      local missing = list_missing(installable, installed)
      if #missing == 0 then
        if waited > 0 then
          print(string.format("Waited %ds for all parsers to finish compiling", waited))
        end

        -- Run the audit inline within the same nvim process
        print ""
        local audit_ok, audit_mod = pcall(dofile, vim.fs.joinpath(repo_root, "scripts", "treesitter_audit.lua"))
        if audit_ok and audit_mod.check then
          audit_mod.check()
        end
        return
      end
      vim.wait(1000)
      waited = waited + 1
    end

    -- Timeout: report which ones are still missing
    local installed = ts.get_installed "parsers"
    local missing = list_missing(installable, installed)
    error("Missing treesitter parsers after waiting: " .. table.concat(missing, ", "))
  end)
end

function M.mason_sync()
  run_step(function()
    refresh_mason_registry()

    local registry = require "mason-registry"
    local installable_ensure = {}
    local expected_packages = {}
    local unsupported_packages = {}
    local seen_expected = {}
    local seen_unsupported = {}

    for _, item in ipairs(mason_ensure_installed()) do
      local mapped = map_mason_name(item)
      local ok_pkg, pkg = pcall(registry.get_package, mapped)
      if ok_pkg and pkg and is_mason_platform_unsupported(pkg) then
        if not seen_unsupported[mapped] then
          seen_unsupported[mapped] = true
          table.insert(unsupported_packages, mapped)
        end
      else
        table.insert(installable_ensure, item)
        if not seen_expected[mapped] then
          seen_expected[mapped] = true
          table.insert(expected_packages, mapped)
        end
      end
    end

    if #unsupported_packages > 0 then
      table.sort(unsupported_packages)
      print("Skipping Mason packages unsupported on this platform: " .. table.concat(unsupported_packages, ", "))
    end

    local installer = require "mason-tool-installer"
    installer.setup {
      ensure_installed = installable_ensure,
      auto_update = false,
      run_on_start = false,
      start_delay = 0,
      debounce_hours = nil,
    }

    vim.cmd "MasonToolsInstallSync"

    local missing = {}
    for _, package in ipairs(expected_packages) do
      if not registry.is_installed(package) then
        table.insert(missing, package)
      end
    end

    table.sort(missing)
    if #missing > 0 then
      error("Missing Mason packages: " .. table.concat(missing, ", "))
    end
  end)
end

function M.startup_smoke()
  run_step(function()
    for _, case in ipairs(smoke_cases()) do
      vim.v.errmsg = ""
      vim.cmd("silent edit " .. vim.fn.fnameescape(case.path))
      vim.wait(case.wait_ms or 500, function()
        return false
      end, 50)

      local errmsg = vim.v.errmsg
      if errmsg ~= "" and not should_ignore_smoke_errmsg(vim.bo.filetype, errmsg) then
        error(case.path .. ": " .. errmsg)
      end
    end

    vim.v.errmsg = ""
  end)
end

return M
