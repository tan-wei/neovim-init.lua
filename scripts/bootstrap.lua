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

local function mason_ensure_installed()
  local ensure_installed = vim.deepcopy(mason_packages.lsp_servers)
  vim.list_extend(ensure_installed, mason_packages.tools)
  vim.list_extend(ensure_installed, mason_packages.dap_adapters)
  return ensure_installed
end

local function dump_mason_install_failure(handle, err)
  local pkg_name = handle and handle.package and handle.package.name or "<unknown>"
  io.stderr:write(string.format("\n--- Mason install failed: %s ---\n", pkg_name))
  if err ~= nil then
    io.stderr:write("Error: " .. tostring(err) .. "\n")
  end

  local buffers = handle and handle.stdio_sink and handle.stdio_sink.buffers or nil
  if buffers then
    local stderr = table.concat(buffers.stderr or {})
    if stderr ~= "" then
      io.stderr:write("stderr:\n" .. stderr .. "\n")
    end
    local stdout = table.concat(buffers.stdout or {})
    if stdout ~= "" then
      io.stderr:write("stdout:\n" .. stdout .. "\n")
    end
  end
  io.stderr:write(string.format("--- End Mason failure: %s ---\n", pkg_name))
  io.stderr:flush()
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
  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "rust", "Cargo.toml"), {
    "[package]",
    'name = "bootstrap_smoke"',
    'version = "0.1.0"',
    'edition = "2021"',
  })
  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "rust", "src", "main.rs"), {
    "fn main() {",
    '    println!("bootstrap smoke");',
    "}",
  })

  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "go", "go.mod"), {
    "module bootstrap_smoke",
    "",
    "go 1.22",
  })
  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "go", "main.go"), {
    "package main",
    "",
    "func main() {}",
  })

  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "ruby", "main.rb"), {
    "puts 'bootstrap smoke'",
  })

  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "cpp", "CMakeLists.txt"), {
    "cmake_minimum_required(VERSION 3.20)",
    "project(bootstrap_smoke LANGUAGES C CXX)",
    "add_executable(smoke_c main.c)",
    "add_executable(smoke_cpp main.cpp)",
  })
  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "cpp", "main.c"), {
    "int main(void) {",
    "  return 0;",
    "}",
  })
  write_smoke_fixture(vim.fs.joinpath(smoke_fixture_dir, "cpp", "main.cpp"), {
    "int main() {",
    "  return 0;",
    "}",
  })
end

local function smoke_cases()
  ensure_smoke_fixtures()

  return {
    { path = vim.fs.joinpath(repo_root, "init.lua") },
    { path = vim.fs.joinpath(smoke_fixture_dir, "rust", "src", "main.rs") },
    { path = vim.fs.joinpath(repo_root, "justfile") },
    { path = vim.fs.joinpath(smoke_fixture_dir, "go", "main.go") },
    { path = vim.fs.joinpath(smoke_fixture_dir, "ruby", "main.rb") },
    { path = vim.fs.joinpath(smoke_fixture_dir, "cpp", "main.c") },
    { path = vim.fs.joinpath(smoke_fixture_dir, "cpp", "main.cpp") },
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
    end

    repair_treesitter_query_links()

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
        local audit_path = vim.fs.joinpath(repo_root, "scripts", "treesitter_audit.lua")
        local audit_ok, audit_mod = pcall(dofile, audit_path)
        if not audit_ok then
          error("Failed to load treesitter_audit.lua: " .. tostring(audit_mod))
        end
        if type(audit_mod) == "table" and type(audit_mod.check) == "function" then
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
    local installable_ensure, unsupported_packages, expected_packages =
      mason_packages.filter_supported(mason_ensure_installed())

    if #unsupported_packages > 0 then
      print("Skipping Mason packages unsupported on this platform: " .. table.concat(unsupported_packages, ", "))
    end

    registry:on("package:install:handle", function(handle)
      if handle and handle.package then
        handle.package:once("install:failed", function(err)
          dump_mason_install_failure(handle, err)
        end)
      end
    end)

    local installer = require "mason-tool-installer"
    installer.setup {
      ensure_installed = installable_ensure,
      auto_update = true,
      run_on_start = false,
      start_delay = 0,
      debounce_hours = nil,
      integrations = {
        ["mason-nvim-dap"] = true,
      },
    }

    vim.cmd "MasonToolsUpdateSync"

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
    if vim.v.errmsg ~= "" then
      error("Startup error before smoke fixtures: " .. vim.v.errmsg)
    end

    for _, case in ipairs(smoke_cases()) do
      -- Fail loudly if a fixture path goes stale instead of silently editing a
      -- brand-new empty buffer.
      if not vim.uv.fs_stat(case.path) then
        error("Missing smoke fixture: " .. case.path)
      end

      vim.v.errmsg = ""
      local started = vim.uv.hrtime()
      vim.cmd("silent edit " .. vim.fn.fnameescape(case.path))
      vim.wait(case.wait_ms or 500, function()
        return false
      end, 50)

      local elapsed_ms = math.floor((vim.uv.hrtime() - started) / 1e6)
      local bufnr = vim.api.nvim_get_current_buf()
      local ft = vim.bo[bufnr].filetype
      local ts_active = vim.treesitter.highlighter.active[bufnr] ~= nil
      local clients = {}
      for _, client in ipairs(vim.lsp.get_clients { bufnr = bufnr }) do
        table.insert(clients, client.name)
      end
      table.sort(clients)
      local rel = vim.fs.relpath(repo_root, case.path) or vim.fs.basename(case.path)
      io.stdout:write(
        string.format(
          "[smoke] %-22s ft=%-10s ts=%-3s lsp=%-20s (%dms)\n",
          rel,
          ft ~= "" and ft or "-",
          ts_active and "yes" or "no",
          #clients > 0 and table.concat(clients, ",") or "-",
          elapsed_ms
        )
      )
      io.stdout:flush()

      local errmsg = vim.v.errmsg
      if errmsg ~= "" and not should_ignore_smoke_errmsg(vim.bo.filetype, errmsg) then
        error(case.path .. ": " .. errmsg)
      end
    end

    vim.v.errmsg = ""
  end)
end

local function ci_cache_label(hit, matched)
  if vim.env.CI_CACHE_BYPASS == "true" then
    return "bypassed"
  end
  if hit == "true" then
    return "exact hit"
  end
  if type(matched) == "string" and matched ~= "" then
    return "restored"
  end
  if hit == nil and matched == nil then
    return nil
  end
  return "miss"
end

local function format_list_preview(items, limit)
  if #items == 0 then
    return "none"
  end
  if #items <= limit then
    return table.concat(items, ", ")
  end
  local head = {}
  for i = 1, limit do
    head[i] = items[i]
  end
  return string.format("%s (+%d more)", table.concat(head, ", "), #items - limit)
end

local function collect_ci_snapshot()
  local ver = vim.version()
  local uname = vim.uv.os_uname()
  local cpus = #(vim.uv.cpu_info() or {})
  local mem_gib = (vim.uv.get_total_memory() or 0) / (1024 * 1024 * 1024)
  local env_info = require "util.env_info"
  local env_data = env_info.collect(true)

  local profile_tier = "full"
  local profile_source = "default"
  local profile_at_least_medium = true
  local profile_is_full = true
  local ok_prof, prof = pcall(require, "user.profile")
  if ok_prof and type(prof.resolve) == "function" then
    profile_tier, profile_source = prof.resolve()
    profile_at_least_medium = prof.at_least "medium"
    profile_is_full = prof.is_full()
  end

  local lazy_info = { total = 0, loaded = 0, disabled = 0, startuptime = nil }
  local ok_lazy, lazy = pcall(require, "lazy")
  if ok_lazy and lazy then
    local stats = lazy.stats()
    lazy_info.total = stats.count or 0
    lazy_info.loaded = stats.loaded or 0
    lazy_info.startuptime = stats.startuptime
    local ok_cfg, lazy_cfg = pcall(require, "lazy.core.config")
    if ok_cfg and lazy_cfg and lazy_cfg.spec and lazy_cfg.spec.disabled then
      lazy_info.disabled = vim.tbl_count(lazy_cfg.spec.disabled)
    end
  end

  local yanky_storage = "unknown"
  if not profile_is_full then
    yanky_storage = string.format("disabled (tier: %s)", profile_tier)
  else
    local ok_provider, provider = pcall(require, "util.provider")
    local ok_yanky_cfg, yanky_cfg = pcall(require, "yanky.config")
    if ok_yanky_cfg and yanky_cfg.options and yanky_cfg.options.ring and yanky_cfg.options.ring.storage then
      yanky_storage = yanky_cfg.options.ring.storage
    elseif ok_provider and provider.sqlite_support then
      yanky_storage = provider.sqlite_support() and "sqlite (expected)" or "shada (fallback)"
    end
  end

  local ts_info = { installed = 0, expected = 0, missing = {}, disabled = not profile_at_least_medium }
  if not ts_info.disabled then
    local ok_ts, ts = pcall(require, "nvim-treesitter")
    local ok_parsers, parsers_mod = pcall(require, "nvim-treesitter.parsers")
    if ok_ts and ok_parsers then
      local installable = {}
      for _, p in ipairs(treesitter_parsers) do
        local spec = parsers_mod[p]
        if spec and spec.tier ~= 4 and spec.install_info then
          table.insert(installable, p)
        end
      end
      local installed = ts.get_installed "parsers"
      ts_info.expected = #installable
      ts_info.installed = #installed
      ts_info.missing = list_missing(installable, installed)
    end
  end

  local mason_info =
    { installed = 0, expected = 0, unsupported = {}, missing = {}, disabled = not profile_at_least_medium }
  if not mason_info.disabled then
    local ok_reg, registry = pcall(require, "mason-registry")
    if ok_reg and registry then
      local _, unsupported, expected = mason_packages.filter_supported(mason_ensure_installed())
      mason_info.expected = #expected
      mason_info.unsupported = unsupported
      for _, pkg in ipairs(expected) do
        if registry.is_installed(pkg) then
          mason_info.installed = mason_info.installed + 1
        else
          table.insert(mason_info.missing, pkg)
        end
      end
      table.sort(mason_info.missing)
    end
  end

  local checks = {}
  local check_specs = {
    { "profile-smoke", vim.env.CI_CHECK_PROFILE_SMOKE },
    { "bootstrap-smoke", vim.env.CI_CHECK_BOOTSTRAP_SMOKE },
    { "keymap-audit", vim.env.CI_CHECK_KEYMAP_AUDIT },
    { "colorscheme", vim.env.CI_CHECK_COLORSCHEME },
    { "health", vim.env.CI_CHECK_HEALTH },
    { "session", vim.env.CI_CHECK_SESSION },
  }
  local outcome_labels = {
    success = { text = "pass", md = "✅ pass" },
    failure = { text = "FAIL", md = "❌ fail" },
    skipped = { text = "skipped", md = "⏭️ skipped" },
    cancelled = { text = "cancelled", md = "⚠️ cancelled" },
  }
  for _, spec in ipairs(check_specs) do
    local raw = spec[2]
    if type(raw) == "string" and raw ~= "" then
      local mapped = outcome_labels[raw] or { text = raw, md = raw }
      table.insert(checks, { name = spec[1], text = mapped.text, md = mapped.md })
    end
  end

  local caches = {}
  local cache_specs = {
    { "lazy-shared", vim.env.CI_CACHE_LAZY_SHARED_HIT, vim.env.CI_CACHE_LAZY_SHARED_KEY },
    { "lazy-native", vim.env.CI_CACHE_LAZY_NATIVE_HIT, vim.env.CI_CACHE_LAZY_NATIVE_KEY },
  }
  if not ts_info.disabled then
    table.insert(cache_specs, { "treesitter", vim.env.CI_CACHE_TS_HIT, vim.env.CI_CACHE_TS_KEY })
  end
  if not mason_info.disabled then
    table.insert(cache_specs, { "mason", vim.env.CI_CACHE_MASON_HIT, vim.env.CI_CACHE_MASON_KEY })
  end
  for _, spec in ipairs(cache_specs) do
    local label = ci_cache_label(spec[2], spec[3])
    if label then
      table.insert(caches, { name = spec[1], status = label })
    end
  end

  local colorscheme_count = 0
  local ok_cs, cs = pcall(require, "util.colorschemes")
  if ok_cs and type(cs.all) == "function" then
    colorscheme_count = #cs.all()
  end

  return {
    runner = vim.env.CI_RUNNER_LABEL or string.format("%s (%s)", uname.sysname, uname.machine),
    profile = { tier = profile_tier, source = profile_source },
    nvim_version = string.format(
      "%d.%d.%d%s%s",
      ver.major,
      ver.minor,
      ver.patch,
      ver.prerelease and "-dev" or "",
      ver.build and ver.build ~= "" and ("+" .. ver.build) or ""
    ),
    luajit = jit and jit.version or _VERSION,
    ts_abi = vim.treesitter.language_version,
    uname = uname,
    cpus = cpus,
    mem_gib = mem_gib,
    paths = {
      config = vim.fs.normalize(vim.fn.stdpath "config"),
      data = vim.fs.normalize(vim.fn.stdpath "data"),
      state = vim.fs.normalize(vim.fn.stdpath "state"),
      cache = vim.fs.normalize(vim.fn.stdpath "cache"),
    },
    env_vars = {
      NVIM_APPNAME = vim.env.NVIM_APPNAME or "nvim",
      NVIM_TIER = vim.env.NVIM_TIER or "(unset)",
      LIBSQLITE = vim.env.LIBSQLITE or "(unset)",
      HOMEBREW_PREFIX = vim.env.HOMEBREW_PREFIX or "(unset)",
    },
    lazy = lazy_info,
    yanky_storage = yanky_storage,
    colorscheme_count = colorscheme_count,
    treesitter = ts_info,
    mason = mason_info,
    checks = checks,
    caches = caches,
    env_info = env_info,
    env_data = env_data,
  }
end

function M.ci_info()
  run_step(function()
    local s = collect_ci_snapshot()
    local in_gha = vim.env.GITHUB_ACTIONS == "true"

    local function write_group(title, body)
      if in_gha then
        io.stdout:write("\n::group::" .. title .. "\n")
      else
        io.stdout:write("\n=== " .. title .. " ===\n")
      end
      io.stdout:write(body .. "\n")
      if in_gha then
        io.stdout:write "::endgroup::\n"
      end
    end

    local ts_text = s.treesitter.disabled and string.format("disabled (tier: %s)", s.profile.tier)
      or string.format(
        "%d/%d installed (missing: %s)",
        s.treesitter.installed,
        s.treesitter.expected,
        format_list_preview(s.treesitter.missing, 10)
      )
    local mason_text = s.mason.disabled and string.format("disabled (tier: %s)", s.profile.tier)
      or string.format(
        "%d/%d installed | unsupported=%d (%s) | missing=%d (%s)",
        s.mason.installed,
        s.mason.expected,
        #s.mason.unsupported,
        format_list_preview(s.mason.unsupported, 10),
        #s.mason.missing,
        format_list_preview(s.mason.missing, 10)
      )

    local summary_lines = {
      string.format("Runner:      %s", s.runner),
      string.format("Profile:     %s (source: %s)", s.profile.tier, s.profile.source),
      string.format("Neovim:      %s | %s | TS ABI %s", s.nvim_version, s.luajit, tostring(s.ts_abi)),
      string.format(
        "Host:        %s %s (%s) | %d CPUs | %.1f GiB RAM",
        s.uname.sysname,
        s.uname.machine,
        s.uname.release,
        s.cpus,
        s.mem_gib
      ),
      string.format(
        "Lazy.nvim:   %d plugins (%d loaded, %d disabled)%s",
        s.lazy.total,
        s.lazy.loaded,
        s.lazy.disabled,
        s.lazy.startuptime and s.lazy.startuptime > 0 and string.format(" | startup %.2f ms", s.lazy.startuptime) or ""
      ),
      string.format("Backends:    yanky=%s | colorschemes=%d", s.yanky_storage, s.colorscheme_count),
      string.format("Tree-sitter: %s", ts_text),
      string.format("Mason:       %s", mason_text),
      string.format(
        "Paths:       config=%s | data=%s | state=%s | cache=%s",
        s.paths.config,
        s.paths.data,
        s.paths.state,
        s.paths.cache
      ),
      string.format(
        "Env vars:    NVIM_APPNAME=%s | NVIM_TIER=%s | LIBSQLITE=%s | HOMEBREW_PREFIX=%s",
        s.env_vars.NVIM_APPNAME,
        s.env_vars.NVIM_TIER,
        s.env_vars.LIBSQLITE,
        s.env_vars.HOMEBREW_PREFIX
      ),
    }

    if #s.checks > 0 then
      local parts = {}
      for _, c in ipairs(s.checks) do
        table.insert(parts, c.name .. "=" .. c.text)
      end
      table.insert(summary_lines, "Checks:      " .. table.concat(parts, " | "))
    end

    if #s.caches > 0 then
      local parts = {}
      for _, c in ipairs(s.caches) do
        table.insert(parts, c.name .. "=" .. c.status)
      end
      table.insert(summary_lines, "CI Caches:   " .. table.concat(parts, " | "))
    end

    write_group("CI Runtime & Bootstrap Summary — " .. s.runner, table.concat(summary_lines, "\n"))
    write_group("EnvInfo Report — " .. s.runner, s.env_info.format_text(s.env_data, 100))
    io.stdout:flush()

    local summary_path = vim.env.GITHUB_STEP_SUMMARY
    if type(summary_path) == "string" and summary_path ~= "" then
      local ts_md = s.treesitter.disabled and string.format("`disabled` (tier: `%s`)", s.profile.tier)
        or string.format(
          "`%d/%d` installed (missing: `%s`)",
          s.treesitter.installed,
          s.treesitter.expected,
          format_list_preview(s.treesitter.missing, 10)
        )
      local mason_md = s.mason.disabled and string.format("`disabled` (tier: `%s`)", s.profile.tier)
        or string.format(
          "`%d/%d` installed · skipped `%d` (`%s`) · missing `%d` (`%s`)",
          s.mason.installed,
          s.mason.expected,
          #s.mason.unsupported,
          format_list_preview(s.mason.unsupported, 10),
          #s.mason.missing,
          format_list_preview(s.mason.missing, 10)
        )

      local md = {
        string.format("### %s", s.runner),
        "",
        "| Metric | Value |",
        "| --- | --- |",
        string.format("| Profile Tier | `%s` (`%s`) |", s.profile.tier, s.profile.source),
        string.format("| Neovim | `%s` (`%s`, TS ABI `%s`) |", s.nvim_version, s.luajit, tostring(s.ts_abi)),
        string.format(
          "| Host | `%s %s` (`%d CPUs`, `%.1f GiB RAM`) |",
          s.uname.sysname,
          s.uname.machine,
          s.cpus,
          s.mem_gib
        ),
        string.format(
          "| Lazy.nvim | `%d` plugins (`%d` loaded, `%d` disabled) |",
          s.lazy.total,
          s.lazy.loaded,
          s.lazy.disabled
        ),
        string.format("| Colorschemes | `%d` registered |", s.colorscheme_count),
        string.format("| Yanky storage | `%s` (`LIBSQLITE=%s`) |", s.yanky_storage, s.env_vars.LIBSQLITE),
        string.format("| Tree-sitter | %s |", ts_md),
        string.format("| Mason | %s |", mason_md),
      }
      if #s.checks > 0 then
        local parts = {}
        for _, c in ipairs(s.checks) do
          table.insert(parts, string.format("`%s`: %s", c.name, c.md))
        end
        table.insert(md, "| Checks | " .. table.concat(parts, " · ") .. " |")
      end
      if #s.caches > 0 then
        local parts = {}
        for _, c in ipairs(s.caches) do
          table.insert(parts, string.format("`%s`: %s", c.name, c.status))
        end
        table.insert(md, "| CI Caches | " .. table.concat(parts, " · ") .. " |")
      end
      table.insert(md, "")
      table.insert(md, "<details>\n<summary>Full EnvInfo details</summary>\n")
      table.insert(md, s.env_info.format_markdown(s.env_data))
      table.insert(md, "</details>\n\n---\n")

      local f = io.open(summary_path, "a")
      if f then
        f:write(table.concat(md, "\n"))
        f:close()
      end
    end
  end)
end

return M
