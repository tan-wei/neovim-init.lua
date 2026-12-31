---@type LazyPluginSpec
local M = {
  "nvim-neotest/neotest",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    "stevearc/overseer.nvim",
    "vim-test/vim-test",
    {
      "nvim-neotest/neotest-vim-test",
      dependencies = {
        "nvim-lua/plenary.nvim",
      },
    },
    -- Alternative Rust adapter (Tree-sitter discovery without waiting for rust-analyzer, cargo-nextest-based):
    -- "rouge8/neotest-rust",
    "nvim-neotest/nvim-nio",
    {
      "fredrikaverpil/neotest-golang",
      dependencies = {
        "nvim-lua/plenary.nvim",
      },
    },
    {
      "nvim-neotest/neotest-python",
      dependencies = {
        "nvim-lua/plenary.nvim",
      },
    },
    {
      "orjangj/neotest-ctest",
      dependencies = {
        "nvim-lua/plenary.nvim",
      },
    },
    {
      "nvim-neotest/neotest-plenary",
      dependencies = {
        "nvim-lua/plenary.nvim",
      },
    },
  },
  lazy = true,
  cmd = "Neotest",
}

local ctest_source_extensions = {
  c = true,
  cc = true,
  cpp = true,
  cxx = true,
  ["c++"] = true,
}

local ctest_test_file_patterns = {
  path = { "^test/", "^tests/", "/test/", "/tests/" },
  stem = { "^test_", "^tests_", "_test$", "_tests$", "^s%d%d%d%d_" },
}

local function matches_any_pattern(text, patterns)
  for _, pattern in ipairs(patterns) do
    if text:match(pattern) then
      return true
    end
  end

  return false
end

local function parse_ctest_file(file)
  local normalized = vim.fs.normalize(file):lower()
  local basename = vim.fs.basename(normalized)
  local stem, extension = basename:match "^(.*)%.([^.]+)$"

  return normalized, stem, extension
end

local function is_ctest_test_file(file)
  local normalized, stem, extension = parse_ctest_file(file)

  if extension == nil or ctest_source_extensions[extension] ~= true then
    return false
  end

  return matches_any_pattern(normalized, ctest_test_file_patterns.path)
    or matches_any_pattern(stem, ctest_test_file_patterns.stem)
end

local function lookup_cmake_target_for_file(cfg, file_path)
  local all_targets = cfg:build_targets_with_sources()
  local sources = all_targets and all_targets.data and all_targets.data.sources
  if type(sources) ~= "table" then
    return nil
  end

  local target_file = vim.fs.normalize(file_path):lower()
  for _, entry in ipairs(sources) do
    if type(entry.path) == "string" and vim.fs.normalize(entry.path):lower() == target_file then
      return entry.name
    end
  end

  return nil
end

local function find_cmake_target_for_file(cmake, file_path)
  local cfg = cmake.get_config()
  if not cfg or type(cfg.build_targets_with_sources) ~= "function" then
    return nil
  end

  local target = lookup_cmake_target_for_file(cfg, file_path)
  if target then
    return target
  end

  -- cmake-tools caches _virtual_targets in memory; refresh from CMake File API
  -- replies when a newly added file (e.g. via external configure) is missing.
  if type(cfg.update_targets) == "function" then
    pcall(cfg.update_targets, cfg)
    return lookup_cmake_target_for_file(cfg, file_path)
  end

  return nil
end

local function has_empty_ctest_filter(spec)
  local command = spec and spec.command
  if type(command) ~= "string" then
    return false
  end

  return command:match "%-I 0,0,0,%s*$" ~= nil or command:match "%-I 0,0,0,%s+" ~= nil
end

local function warn_if_no_ctest_matches(spec, file_path, nio)
  if not has_empty_ctest_filter(spec) then
    return
  end

  nio.scheduler()
  vim.notify(
    ("neotest-ctest: CTest found no matching tests for %s; run :CMakeGenerate or reconfigure the project."):format(
      vim.fs.basename(file_path)
    ),
    vim.log.levels.WARN,
    { title = "neotest-ctest" }
  )
end

local function make_build_failed_spec(message)
  local output_path = vim.fn.tempname()
  local file = io.open(output_path, "w")
  if file then
    file:write(message .. "\n")
    file:close()
  end

  return {
    command = {},
    strategy = function()
      return {
        is_complete = function()
          return true
        end,
        output = function()
          return output_path
        end,
        stop = function() end,
        output_stream = function()
          return function()
            return nil
          end
        end,
        attach = function() end,
        result = function()
          return 1
        end,
      }
    end,
    context = {
      cmake_build_failed = true,
      build_error = message,
    },
  }
end

local pending_qf_win = nil

local function wrap_ctest_with_cmake_tools(adapter)
  local orig_build_spec = adapter.build_spec
  local orig_results = adapter.results

  local function handle_cmake_failure(origin_win, result, fallback_msg)
    -- Keep focus out of quickfix while neotest's output_panel initializes its
    -- temporary floating window (avoids nvim-bqf WinLeave error on floating qf),
    -- then restore focus to the quickfix window right after results finish.
    local cur_win = vim.api.nvim_get_current_win()
    if
      vim.bo[vim.api.nvim_win_get_buf(cur_win)].buftype == "quickfix"
      and vim.api.nvim_win_is_valid(origin_win)
      and origin_win ~= cur_win
    then
      pending_qf_win = cur_win
      vim.api.nvim_set_current_win(origin_win)
    end

    local detail = (result and result.message and result.message ~= "") and result.message or fallback_msg
    return make_build_failed_spec(detail)
  end

  local function run_orig_build_spec(args, pos, nio)
    local task_progress = require "util.task_progress"
    local task_key = "neotest_ctest_discover:" .. pos.path
    nio.scheduler()
    task_progress.start(task_key, {
      icon = "󰙨",
      label = "CTest Discover",
      pattern = "star",
    })

    local ok, spec_or_err = pcall(orig_build_spec, args)
    nio.scheduler()
    task_progress.stop(task_key)

    if not ok then
      error(spec_or_err)
    end

    warn_if_no_ctest_matches(spec_or_err, pos.path, nio)
    return spec_or_err
  end

  adapter.build_spec = function(args)
    local pos = args and args.tree and args.tree:data()
    if not pos or not pos.path or (pos.type ~= "file" and pos.type ~= "namespace" and pos.type ~= "test") then
      return orig_build_spec(args)
    end

    local nio = require "nio"
    nio.scheduler()

    if require("util.project_config").get "neotest_ctest_auto_build" == false then
      return run_orig_build_spec(args, pos, nio)
    end

    local ok, cmake = pcall(require, "cmake-tools")
    if not ok or not cmake.is_cmake_project() then
      return run_orig_build_spec(args, pos, nio)
    end

    local origin_win = vim.api.nvim_get_current_win()
    local target = find_cmake_target_for_file(cmake, pos.path)
    if not target then
      -- Newly added source files (e.g. GLOB CONFIGURE_DEPENDS) are missing from
      -- CMake File API replies until configure runs; regenerate first so we can
      -- resolve and build only this file's target instead of the whole project.
      local gen_done = nio.control.future()
      cmake.generate({}, function(gen_result)
        pcall(gen_done.set, gen_result)
      end)

      local gen_result = gen_done.wait()
      if not (gen_result and gen_result:is_ok()) then
        nio.scheduler()
        return handle_cmake_failure(origin_win, gen_result, "CMake configure failed")
      end

      nio.scheduler()
      target = find_cmake_target_for_file(cmake, pos.path)
    end

    local build_opts = target and { target = target }
      or (cmake.get_build_target() == nil and not cmake.has_cmake_preset() and { target = "all" } or {})

    local done = nio.control.future()
    cmake.build(build_opts, function(result)
      pcall(done.set, result)
    end)

    local result = done.wait()
    if not (result and result:is_ok()) then
      nio.scheduler()
      return handle_cmake_failure(
        origin_win,
        result,
        "CMake build failed" .. (target and (" for target " .. target) or "")
      )
    end

    if not target then
      nio.scheduler()
      local cfg = cmake.get_config()
      if cfg and type(cfg.update_targets) == "function" then
        pcall(cfg.update_targets, cfg)
      end
    end

    return run_orig_build_spec(args, pos, nio)
  end

  adapter.results = function(spec, result, tree)
    if spec and spec.context and spec.context.cmake_build_failed then
      local failed = {}
      for _, node in tree:iter() do
        failed[node.id] = {
          status = "failed",
          short = spec.context.build_error,
          output = result.output,
        }
      end
      return failed
    end

    -- Upstream `neotest-ctest/framework/gtest.lua` passes `string.match(...)`
    -- directly to `vim.trim()` before checking for `nil`, crashing the neotest
    -- coroutine whenever a test aborts/segfaults/times out without printing a
    -- `[  FAILED  ]` footer. Guard `parse_errors` via a shallow spec copy so
    -- the test is still reported as failed with its raw output intact.
    local framework = spec and spec.context and spec.context.framework
    if type(framework) == "table" and type(framework.parse_errors) == "function" then
      local orig_parse_errors = framework.parse_errors
      local safe_framework = setmetatable({
        parse_errors = function(output)
          if type(output) ~= "string" then
            return {}
          end
          local ok, errors = pcall(orig_parse_errors, output)
          return (ok and type(errors) == "table") and errors or {}
        end,
      }, { __index = framework })
      local safe_context = setmetatable({ framework = safe_framework }, { __index = spec.context })
      local safe_spec = setmetatable({ context = safe_context }, { __index = spec })
      return orig_results(safe_spec, result, tree)
    end

    return orig_results(spec, result, tree)
  end

  return adapter
end

M.config = function()
  local neotest_ns = vim.api.nvim_create_namespace "neotest"
  vim.diagnostic.config({
    virtual_text = {
      format = function(diagnostic)
        -- Convert newlines, tabs and whitespaces into a single whitespace
        -- for improved virtual text readability
        local message = diagnostic.message:gsub("[\r\n\t%s]+", " ")
        return message
      end,
    },
  }, neotest_ns)

  -- Alternative Rust adapter: rouge8/neotest-rust
  -- Characteristics vs rustaceanvim.neotest:
  -- - Discovers tests via Tree-sitter immediately (does not require rust-analyzer to be attached/indexed).
  -- - Runs tests via cargo-nextest by default, whereas rustaceanvim.neotest delegates discovery/commands to
  --   rust-analyzer runnables and DAP debugging to rustaceanvim.dap.
  -- - Needs the build_spec fallback below when a Cargo toolchain emits lib test binaries under build/.../out/
  --   instead of deps/ (neotest-rust only scans deps/ for DAP).
  --
  -- local rust_adapter = require "neotest-rust" { allow_file_types = { "rust" } }
  -- local rust_build_spec = rust_adapter.build_spec
  -- rust_adapter.build_spec = function(args)
  --   local spec = rust_build_spec(args)
  --   if not spec or args.strategy ~= "dap" or spec.strategy.program then
  --     return spec
  --   end
  --
  --   local root = spec.cwd
  --   local path = args.tree:data().path
  --   local lib = vim.fs.joinpath(root, "src", "lib.rs")
  --   if not vim.startswith(path, vim.fs.joinpath(root, "src") .. "/") or not vim.uv.fs_stat(lib) then
  --     return spec
  --   end
  --
  --   local result = vim
  --     .system({ "cargo", "test", "--lib", "--message-format=json", "--no-run", "--quiet" }, {
  --       cwd = root,
  --       text = true,
  --     })
  --     :wait()
  --   if result.code ~= 0 then
  --     error(result.stderr or "Unable to build Rust library tests")
  --   end
  --
  --   for line in result.stdout:gmatch "[^\n]+" do
  --     local ok, artifact = pcall(vim.json.decode, line)
  --     if ok and artifact.reason == "compiler-artifact" and artifact.target.src_path == lib then
  --       spec.strategy.program = artifact.executable
  --       break
  --     end
  --   end
  --
  --   return spec
  -- end

  require("neotest").setup {
    consumers = {
      overseer = require "neotest.consumers.overseer",
      cmake_qf_focus = function(client)
        client.listeners.results = function(_, _, partial)
          if partial or not pending_qf_win then
            return
          end

          local win = pending_qf_win
          pending_qf_win = nil
          vim.defer_fn(function()
            if vim.api.nvim_win_is_valid(win) then
              vim.api.nvim_set_current_win(win)
            end
          end, 50)
        end
      end,
    },
    adapters = {
      require "rustaceanvim.neotest",
      require "neotest-golang",
      require "neotest-python" {
        dap = { justMyCode = false },
      },
      require "neotest-plenary",
      -- CTest may launch a wrapper instead of the test binary; neotest-ctest also expects
      -- CTest's JUnit output after DAP runs, so leave C/C++ test debugging disabled.
      wrap_ctest_with_cmake_tools(require("neotest-ctest").setup {
        is_test_file = is_ctest_test_file,
      }),
    },
  }
end

return M
