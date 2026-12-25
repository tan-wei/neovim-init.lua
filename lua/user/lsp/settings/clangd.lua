local compile_commands = require "util.compile_commands"
local provider = require "util.provider"

local MIN_NOFILE = 4096

local function wrap_with_nofile_limit(cmd)
  if require("util.os").is_windows() or not provider.executable_exist "/bin/sh" then
    return cmd
  end

  local script = table.concat({
    "cur=$(ulimit -Sn 2>/dev/null || true)",
    'case "$cur" in',
    '  ""|*[!0-9]*) ;;',
    "  *)",
    '    if [ "$cur" -lt ' .. MIN_NOFILE .. " ]; then",
    "      ulimit -Sn " .. MIN_NOFILE .. " 2>/dev/null || {",
    "        hard=$(ulimit -Hn 2>/dev/null || true)",
    '        case "$hard" in',
    '          ""|*[!0-9]*) ;;',
    '          *) [ "$hard" -gt "$cur" ] && ulimit -Sn "$hard" 2>/dev/null || true ;;',
    "        esac",
    "      }",
    "    fi",
    "    ;;",
    "esac",
    'exec "$@"',
  }, "\n")

  local wrapped = { "/bin/sh", "-c", script, "--" }
  vim.list_extend(wrapped, cmd)
  return wrapped
end

local function get_compile_commands_arg_index(cmd)
  for i, value in ipairs(cmd) do
    if value:find "%-%-compile%-commands%-dir=" then
      return i
    end
  end
end

local function get_compile_commands_dir(cmd)
  local index = get_compile_commands_arg_index(cmd)

  if not index then
    return nil
  end

  return cmd[index]:match "^%-%-compile%-commands%-dir=(.+)$"
end

local function set_compile_commands_dir(cmd, dir)
  local index = get_compile_commands_arg_index(cmd)
  local arg = "--compile-commands-dir=" .. dir

  if index then
    cmd[index] = arg
  else
    table.insert(cmd, arg)
  end
end

local function remove_compile_commands_dir(cmd)
  local index = get_compile_commands_arg_index(cmd)

  if index then
    table.remove(cmd, index)
  end
end

local function normalize_dir(root_dir, dir)
  if not dir or dir == "" or dir:find "%${" then
    return nil
  end

  if vim.fn.fnamemodify(dir, ":p") == dir then
    return vim.fs.normalize(dir)
  end

  if not root_dir or root_dir == "" then
    return nil
  end

  return vim.fs.normalize(root_dir .. "/" .. dir)
end

local function has_project_compile_config(root_dir)
  if not root_dir or root_dir == "" then
    return false
  end

  local root = vim.fs.normalize(root_dir)
  return vim.uv.fs_stat(root .. "/.clangd") ~= nil or compile_commands.has_compile_commands(root)
end

local function clangd_parallelism()
  return "-j=" .. require("util.os").get_parallel_job_count(4, 1)
end

local function build_clangd_cmd(config)
  local cmd = {
    "clangd",
    "--clang-tidy=false",
    "--background-index",
    "--offset-encoding=utf-16",
    clangd_parallelism(),
    "--all-scopes-completion",
    "--completion-style=detailed",
    "--header-insertion=iwyu",
    "--pch-storage=disk",
  }

  local probe_config = {
    cmd = cmd,
    root_dir = config.root_dir,
  }

  local ok, cmake = pcall(require, "cmake-tools")
  if ok then
    cmake.clangd_on_new_config(probe_config)
  end

  local root_dir = config.root_dir

  if has_project_compile_config(root_dir) then
    remove_compile_commands_dir(cmd)
    return cmd
  end

  local compile_commands_dir = normalize_dir(root_dir, get_compile_commands_dir(cmd))
  if compile_commands.has_compile_commands(compile_commands_dir) then
    set_compile_commands_dir(cmd, compile_commands_dir)
    return cmd
  end

  if not root_dir or root_dir == "" then
    remove_compile_commands_dir(cmd)
    return cmd
  end

  local fallback_dir = compile_commands.find_compile_commands_dir(root_dir)
  if fallback_dir then
    set_compile_commands_dir(cmd, fallback_dir)
    return cmd
  end

  remove_compile_commands_dir(cmd)
  return cmd
end

---@type vim.lsp.Config
local M = {
  -- Build argv inside cmd() so cmake-tools and compile_commands fallback take
  -- effect before Neovim spawns clangd (before_init runs after process start).
  cmd = function(dispatchers, config)
    if not provider.executable_exist "clangd" then
      return nil
    end

    local resolved_cmd = build_clangd_cmd(config)
    config._resolved_cmd = resolved_cmd

    return vim.lsp.rpc.start(wrap_with_nofile_limit(resolved_cmd), dispatchers, {
      cwd = config.cmd_cwd or config.root_dir,
      env = config.cmd_env,
      detached = config.detached,
    })
  end,
  init_options = {
    usePlaceholders = true,
    completeUnimported = true,
    clangdFileStatus = true,
  },
  flags = { debounce_text_changes = 150 },
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
}

return M
