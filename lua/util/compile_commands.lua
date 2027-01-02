---@type table<string, any>
local M = {}

local cpp_clients = { clangd = true, ccls = true }
local watchers = {}
local client_watch_path = {}
local cleanup_registered = false

-- Prevent ccls restarts from leaving duplicate CodeLens virtual lines behind.
local function clear_stale_codelens_namespaces(buffers)
  for name, namespace in pairs(vim.api.nvim_get_namespaces()) do
    local client_id = tonumber(name:match "^nvim%.lsp%.codelens:(%d+)$")
    if client_id and not vim.lsp.get_client_by_id(client_id) then
      for bufnr in pairs(buffers) do
        if vim.api.nvim_buf_is_valid(bufnr) then
          vim.api.nvim_buf_clear_namespace(bufnr, namespace, 0, -1)
        end
      end
    end
  end
end

M.enable_ccls_codelens = function(client, bufnr)
  if not (client and client:supports_method "textDocument/codeLens") then
    return
  end

  clear_stale_codelens_namespaces { [bufnr] = true }
  -- Enable at buffer scope rather than `{ client_id, bufnr }`: in Neovim 0.14's
  -- `vim.lsp._capability.enable`, passing both only records the client marker
  -- (`if client ... elseif bufnr`), leaving `is_enabled({ bufnr, client_id })`
  -- false so `Client:_on_detach` skips `on_detach` and crashes in `codelens.lua`.
  vim.lsp.codelens.enable(true, { bufnr = bufnr })
end

local DEFAULT_RESTART_TIMEOUT_MS = 2000
local MAX_HASH_SIZE_BYTES = 16 * 1024 * 1024

---@param path string
---@return string|nil digest, boolean unreadable
local function hash_file(path)
  local stat = vim.uv.fs_stat(path)
  if not stat or stat.type ~= "file" or not stat.size or stat.size == 0 then
    return nil, true
  end
  if stat.size > MAX_HASH_SIZE_BYTES then
    return nil, false
  end

  local fd = vim.uv.fs_open(path, "r", 438)
  if not fd then
    return nil, true
  end

  local raw = vim.uv.fs_read(fd, stat.size, 0)
  vim.uv.fs_close(fd)
  if type(raw) ~= "string" or raw == "" then
    return nil, true
  end

  return vim.fn.sha256(raw), false
end

M.restart_clients = function(clients, reason)
  local workspace_diagnostics = package.loaded["util.workspace_diagnostics"]
  local names = {}
  for _, client in pairs(clients) do
    if vim.lsp.get_client_by_id(client.id) == client then
      names[client.name] = true
      if workspace_diagnostics and type(workspace_diagnostics.stop_client) == "function" then
        workspace_diagnostics.stop_client(client.id)
      end
      local timeout = type(client.exit_timeout) == "number" and client.exit_timeout or DEFAULT_RESTART_TIMEOUT_MS
      client:_restart(timeout)
    end
  end

  if next(names) then
    local restarted = vim.tbl_keys(names)
    table.sort(restarted)
    vim.notify("LSP restarting: " .. table.concat(restarted, ", ") .. " (" .. reason .. ")")
  end
end

local function reload_clients_on_change(clients, reason)
  local to_restart = {}
  local reloaded = {}

  for id, client in pairs(clients) do
    if vim.lsp.get_client_by_id(client.id) == client and not client:is_stopped() then
      if client.name == "ccls" then
        -- Reload ccls in place so it does not emit LspDetach/LspAttach while
        -- clangd is active (avoiding CodeLens flicker and upstream
        -- symbol-usage duplicate extmark races).
        local ok = client:notify("$ccls/reload", {
          dependencies = true,
          whitelist = {},
          blacklist = {},
        })
        if ok then
          reloaded[client.name] = true
        else
          to_restart[id] = client
        end
      else
        to_restart[id] = client
      end
    end
  end

  if next(reloaded) then
    local names = vim.tbl_keys(reloaded)
    table.sort(names)
    vim.notify("LSP reloaded: " .. table.concat(names, ", ") .. " (" .. reason .. ")")
  end

  if next(to_restart) then
    M.restart_clients(to_restart, reason)
  end
end

local project_root_markers = {
  ".clangd",
  "compile_commands.json",
  "compile_flags.txt",
  "CMakeLists.txt",
  ".jj",
  ".git",
}

local path_util = require "util.path"
local normalize_path = path_util.normalize

local function get_upvalue(fn, target)
  if type(fn) ~= "function" then
    return nil
  end

  for index = 1, 20 do
    local name, value = debug.getupvalue(fn, index)
    if not name then
      return nil
    end

    if name == target then
      return value
    end
  end

  return nil
end

local function get_session_dirs()
  local dirs = {
    vim.fn.stdpath "data" .. "/cmake_tools_nvim/",
  }

  if require("util.os").is_windows() then
    table.insert(dirs, vim.fn.expand "~" .. "/AppData/Local/cmake_tools_nvim/")
  else
    table.insert(dirs, vim.fn.expand "~" .. "/.cache/cmake_tools_nvim/")
  end

  return dirs
end

local function get_session_paths(root_dir)
  local clean_path = root_dir:gsub("/", "")
  clean_path = clean_path:gsub("\\", "")
  clean_path = clean_path:gsub(":", "")

  local paths = {}
  for _, dir in ipairs(get_session_dirs()) do
    table.insert(paths, dir .. clean_path .. ".lua")
  end
  return paths
end

local function get_path_filename(path)
  if type(path) == "table" and type(path.filename) == "string" then
    return path.filename
  end

  if type(path) == "string" then
    return path
  end

  return nil
end

local path_is_same_or_within = path_util.is_within

local function get_active_cmake_build_dir(root_dir)
  local ok, cmake = pcall(require, "cmake-tools")
  if not ok then
    return nil
  end

  local config = get_upvalue(cmake.select_cwd, "config")
  if type(config) ~= "table" then
    return nil
  end

  local config_root = normalize_path(config.cwd)
  if not path_is_same_or_within(config_root, root_dir) then
    return nil
  end

  local build_dir = get_path_filename(config.build_directory)
  if build_dir then
    return normalize_path(build_dir)
  end

  if type(config.build_directory_path) == "function" then
    local ok_path, value = pcall(config.build_directory_path, config)
    if ok_path then
      return normalize_path(value)
    end
  end

  return nil
end

local function get_cached_cmake_build_dir(root_dir)
  for _, session_path in ipairs(get_session_paths(root_dir)) do
    if vim.uv.fs_stat(session_path) ~= nil then
      local ok, session = pcall(dofile, session_path)
      if ok and type(session) == "table" and session.build_directory then
        return normalize_path(session.build_directory)
      end
    end
  end

  return nil
end

local function collect_candidate_dirs(root_dir)
  local candidates = {}
  local seen = {}

  local function add(path)
    local normalized = normalize_path(path)
    if normalized and not seen[normalized] then
      seen[normalized] = true
      table.insert(candidates, normalized)
    end
  end

  add(root_dir)
  add(get_active_cmake_build_dir(root_dir))
  add(get_cached_cmake_build_dir(root_dir))
  add(root_dir .. "/build")
  add(root_dir .. "/build/Debug")
  add(root_dir .. "/build/Release")
  add(root_dir .. "/build/RelWithDebInfo")
  add(root_dir .. "/build/MinSizeRel")
  add(root_dir .. "/out")
  add(root_dir .. "/out/Debug")
  add(root_dir .. "/out/Release")
  add(root_dir .. "/out/RelWithDebInfo")
  add(root_dir .. "/out/MinSizeRel")

  return candidates
end

M.find_project_root = function(file_path)
  local normalized = normalize_path(file_path)
  if not normalized then
    return nil
  end

  return vim.fs.root(normalized, project_root_markers)
end

M.has_compile_commands = function(dir)
  return dir and vim.uv.fs_stat(dir .. "/compile_commands.json") ~= nil
end

M.find_compile_commands_dir = function(root_dir)
  local normalized_root = normalize_path(root_dir)
  if not normalized_root then
    return nil
  end

  for _, candidate in ipairs(collect_candidate_dirs(normalized_root)) do
    if M.has_compile_commands(candidate) then
      return candidate
    end
  end

  for _, search_root in ipairs { normalized_root .. "/build", normalized_root .. "/out" } do
    if vim.uv.fs_stat(search_root) ~= nil then
      local matches = vim.fs.find("compile_commands.json", {
        path = search_root,
        upward = false,
        limit = 1,
        type = "file",
      })

      if #matches > 0 then
        return vim.fs.dirname(matches[1])
      end
    end
  end

  return nil
end

local function client_root(client)
  return normalize_path(client.config.root_dir or (client.workspace_folders and client.workspace_folders[1].name))
end

local function client_compile_commands_dir(client)
  local configured_dir, configured_source = nil, nil
  if client.name == "clangd" then
    local cmd = type(client.config.cmd) == "table" and client.config.cmd or client.config._resolved_cmd or {}
    for _, arg in ipairs(cmd) do
      local dir = arg:match "^%-%-compile%-commands%-dir=(.+)$"
      if dir then
        configured_dir = vim.fs.abspath(dir, { cwd = client_root(client) or vim.uv.cwd() })
        configured_source = "--compile-commands-dir"
        break
      end
    end
  elseif client.name == "ccls" then
    local dir = (client.config.init_options or {}).compilationDatabaseDirectory
    if dir then
      configured_dir = vim.fs.abspath(dir, { cwd = client_root(client) or vim.uv.cwd() })
      configured_source = "initializationOptions"
    end
  end

  if configured_dir and M.has_compile_commands(configured_dir) then
    return configured_dir, configured_source
  end

  local root = client_root(client)
  local discovered = M.find_compile_commands_dir(root)
  if discovered then
    return discovered, "auto-discovery"
  end

  return configured_dir, configured_source or "auto-discovery"
end

local function client_compile_commands_path(client)
  local dir = client_compile_commands_dir(client)
  if not dir then
    return nil
  end

  local path = dir .. "/compile_commands.json"
  return vim.uv.fs_realpath(path) or normalize_path(path)
end

M.get_client_compile_commands_path = client_compile_commands_path

local is_absolute_path = path_util.is_absolute

---Read unique source file paths listed in a compile_commands.json file.
---@param path string|nil
---@return string[]|nil
M.read_source_files = function(path)
  if not path or path == "" then
    return nil
  end

  local stat = vim.uv.fs_stat(path)
  if not stat or stat.type ~= "file" or not stat.size or stat.size > 64 * 1024 * 1024 then
    return nil
  end

  local fd = vim.uv.fs_open(path, "r", 438)
  if not fd then
    return nil
  end

  local raw = stat.size > 0 and vim.uv.fs_read(fd, stat.size, 0) or ""
  vim.uv.fs_close(fd)
  if type(raw) ~= "string" then
    return nil
  end

  local ok, entries = pcall(vim.json.decode, raw)
  if not ok or type(entries) ~= "table" then
    return nil
  end

  local files = {}
  local seen = {}
  for _, entry in ipairs(entries) do
    if type(entry) == "table" and type(entry.file) == "string" and entry.file ~= "" then
      local file_path = entry.file
      if not is_absolute_path(file_path) and type(entry.directory) == "string" and entry.directory ~= "" then
        file_path = entry.directory .. "/" .. file_path
      end
      local normalized = normalize_path(file_path)
      if normalized and not seen[normalized] then
        seen[normalized] = true
        table.insert(files, normalized)
      end
    end
  end

  return files
end

local function clients_for_compile_commands(path)
  local clients = {}
  for _, client in pairs(vim.lsp.get_clients()) do
    if cpp_clients[client.name] and client_compile_commands_path(client) == path then
      clients[client.id] = client
    end
  end
  return clients
end

M.show_info = function(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local lines = { "compile_commands.json status" }
  local clients = vim.tbl_filter(function(client)
    return cpp_clients[client.name]
  end, vim.lsp.get_clients { bufnr = bufnr })

  if #clients == 0 then
    table.insert(lines, "No clangd/ccls client is attached to this buffer.")
  end

  for _, client in ipairs(clients) do
    local dir, source = client_compile_commands_dir(client)
    local path = dir and (dir .. "/compile_commands.json") or nil
    local exists = path and vim.uv.fs_stat(path) ~= nil
    table.insert(lines, "")
    table.insert(lines, client.name .. " (client " .. client.id .. ")")
    table.insert(lines, "  configured: " .. (path or "none") .. " [" .. source .. "]")
    table.insert(lines, "  database: " .. (exists and "exists" or "missing"))
    table.insert(lines, "  evidence: startup configuration only")
  end

  table.insert(lines, "")
  table.insert(lines, "Note: LSP exposes no query for the database path actually opened by clangd/ccls.")
  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "Compile Commands" })
end

local function ensure_command()
  if vim.fn.exists ":CompileCommandsInfo" == 2 then
    return
  end
  pcall(vim.api.nvim_del_user_command, "CompileCommandsInfo")
  vim.api.nvim_create_user_command("CompileCommandsInfo", function()
    M.show_info()
  end, { desc = "Show C/C++ compilation database status" })
end

local function close_watcher(path)
  local watched = watchers[path]
  if not watched then
    return
  end

  watchers[path] = nil
  if watched.debounce and not watched.debounce:is_closing() then
    watched.debounce:stop()
    watched.debounce:close()
  end
  if watched.poll and not watched.poll:is_closing() then
    watched.poll:stop()
    watched.poll:close()
  end
end

local function prune_watcher_clients(path)
  local watched = watchers[path]
  if not watched then
    return
  end

  for cid in pairs(watched.clients) do
    local client = vim.lsp.get_client_by_id(cid)
    if not client or client:is_stopped() then
      watched.clients[cid] = nil
      if client_watch_path[cid] == path then
        client_watch_path[cid] = nil
      end
    end
  end

  if next(watched.clients) == nil then
    close_watcher(path)
  end
end

local function detach_client(client_id)
  local path = client_watch_path[client_id]
  if not path then
    return
  end

  client_watch_path[client_id] = nil
  local watched = watchers[path]
  if watched then
    watched.clients[client_id] = nil
    prune_watcher_clients(path)
  end
end

local function close_all_watchers()
  for path in pairs(watchers) do
    close_watcher(path)
  end
  client_watch_path = {}
end

local function ensure_cleanup_autocmds()
  if cleanup_registered then
    return
  end
  cleanup_registered = true

  local group = vim.api.nvim_create_augroup("user-compile-commands-watchers", { clear = true })
  vim.api.nvim_create_autocmd("LspDetach", {
    group = group,
    callback = function(args)
      local client_id = args.data and args.data.client_id
      if not client_id or not client_watch_path[client_id] then
        return
      end

      local client = vim.lsp.get_client_by_id(client_id)
      if not client or client:is_stopped() then
        detach_client(client_id)
        return
      end

      local buffers = vim.tbl_keys(client.attached_buffers)
      if #buffers == 0 or (#buffers == 1 and buffers[1] == args.buf) then
        detach_client(client_id)
      end
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = close_all_watchers,
  })
end

M.attach = function(client)
  if not cpp_clients[client.name] then
    return false
  end

  ensure_command()
  ensure_cleanup_autocmds()

  local dir = client_compile_commands_dir(client)
  if not M.has_compile_commands(dir) then
    return false
  end

  local path = vim.uv.fs_realpath(dir .. "/compile_commands.json") or normalize_path(dir .. "/compile_commands.json")
  local previous_path = client_watch_path[client.id]
  if previous_path and previous_path ~= path then
    detach_client(client.id)
  end

  local watched = watchers[path]
  if watched then
    watched.clients[client.id] = true
    client_watch_path[client.id] = path
    return false
  end

  local poll = vim.uv.new_fs_poll()
  local debounce = vim.uv.new_timer()
  local initial_digest = hash_file(path)
  watched = {
    poll = poll,
    debounce = debounce,
    digest = initial_digest,
    clients = { [client.id] = true },
  }
  local ok = poll:start(
    path,
    1000,
    vim.schedule_wrap(function(err, previous, current)
      if not err and previous and current and watchers[path] == watched then
        watched.debounce:stop()
        watched.debounce:start(
          500,
          0,
          vim.schedule_wrap(function()
            if watchers[path] ~= watched then
              return
            end
            local next_digest, unreadable = hash_file(path)
            if unreadable then
              return
            end
            if next_digest ~= nil and watched.digest ~= nil and next_digest == watched.digest then
              return
            end
            watched.digest = next_digest
            reload_clients_on_change(clients_for_compile_commands(path), "compile_commands.json changed")
          end)
        )
      end
    end)
  )
  if ok then
    watchers[path] = watched
    client_watch_path[client.id] = path
    return true
  else
    poll:close()
    debounce:close()
    return false
  end
end

return M
