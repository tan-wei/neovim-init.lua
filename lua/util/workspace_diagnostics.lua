local compile_commands = require "util.compile_commands"

---@type table<string, any>
local M = {}

local MAX_FILES = 250
local DEFAULT_MAX_SIZE = 1.5 * 1024 * 1024
local BATCH_SIZE = 10
local CLANGD_CONCURRENCY = 2
local CLANGD_FILE_TIMEOUT_MS = 15000
local CLANGD_SUPPRESS_CLEAR_TIMEOUT_MS = 5000
local uri_from_fname = (vim.uri and vim.uri.from_fname) or vim.uri_from_fname

local loaded_clients = {}
local active_scans = {}

-- ccls diagnostics are intentionally silenced in lua/user/lsp/settings/ccls.lua
-- (clangd provides C/C++ diagnostics), so pre-opening files for ccls only wastes I/O.
local skip_clients = {
  ccls = true,
}

local skip_extensions = {
  zst = true,
  gz = true,
  bz2 = true,
  xz = true,
  lzma = true,
  zip = true,
  ["7z"] = true,
  rar = true,
  tar = true,
}

-- Standalone C/C++ headers have no compile_commands.json entry; opening them
-- directly forces clangd to guess fallback flags from a nearby TU (often wrong).
local cpp_header_extensions = {
  h = true,
  hh = true,
  hpp = true,
  hxx = true,
  ipp = true,
  tpp = true,
  inl = true,
}

local skip_path_fragments = {
  "/.git/",
  "/.jj/",
  "/.cache/",
  "/build/",
  "/cmake-build/",
  "/node_modules/",
  "/vendor/",
  "/third_party/",
  "/third-party/",
  "/deps/",
  "/.deps/",
}

-- Send synthetic background didOpen/didClose straight over JSON-RPC so Neovim
-- does not fire `LspNotify` on the active foreground buffer (which would reset
-- and re-request inlay hints and semantic tokens on every scanned file).
local function notify_background(client, method, params)
  if not client or client:is_stopped() then
    return false
  end

  if client.rpc and type(client.rpc.notify) == "function" then
    return client.rpc.notify(method, params)
  end

  return client:notify(method, params)
end

local function emit_lsp_progress(client_id, token, value)
  local handler = vim.lsp.handlers["$/progress"]
  if type(handler) ~= "function" then
    return
  end
  if not vim.lsp.get_client_by_id(client_id) then
    return
  end

  pcall(handler, nil, {
    token = token,
    value = value,
  }, {
    client_id = client_id,
    method = "$/progress",
  })
end

local function finish_scan_progress(scan)
  if not scan or not scan.progress_active then
    return
  end

  scan.progress_active = false
  emit_lsp_progress(scan.client.id, scan.progress_token, {
    kind = "end",
    message = string.format("%d/%d", scan.completed, scan.total),
  })
end

local function stop_client_scan(client_id)
  local scan = active_scans[client_id]
  if not scan then
    return
  end

  active_scans[client_id] = nil
  finish_scan_progress(scan)
  for _, entry in pairs(scan.in_flight) do
    if entry.timer and not entry.timer:is_closing() then
      entry.timer:stop()
      entry.timer:close()
    end
  end
  for _, entry in pairs(scan.suppress_empty_clear) do
    if entry.timer and not entry.timer:is_closing() then
      entry.timer:stop()
      entry.timer:close()
    end
  end

  if scan.client and not scan.client:is_stopped() and scan.handler_installed then
    scan.client.handlers["textDocument/publishDiagnostics"] = scan.prev_handler
  end
end

---@param client_id integer
function M.stop_client(client_id)
  if not client_id then
    return
  end
  stop_client_scan(client_id)
  loaded_clients[client_id] = nil
end

local cleanup_group = vim.api.nvim_create_augroup("user-workspace-diagnostics", { clear = true })
vim.api.nvim_create_autocmd("LspDetach", {
  group = cleanup_group,
  callback = function(args)
    local client_id = args.data and args.data.client_id
    if not client_id then
      return
    end

    local client = vim.lsp.get_client_by_id(client_id)
    if not client or client:is_stopped() then
      stop_client_scan(client_id)
      loaded_clients[client_id] = nil
      return
    end

    local buffers = vim.tbl_keys(client.attached_buffers)
    if #buffers == 0 or (#buffers == 1 and buffers[1] == args.buf) then
      stop_client_scan(client_id)
      loaded_clients[client_id] = nil
    end
  end,
})

local path_util = require "util.path"
local normalize_path = path_util.normalize
local path_is_within = path_util.is_within

local function has_cpp_workspace_config(root)
  local normalized_root = normalize_path(root)
  if not normalized_root then
    return false
  end

  return vim.uv.fs_stat(normalized_root .. "/.clangd") ~= nil
    or vim.uv.fs_stat(normalized_root .. "/compile_flags.txt") ~= nil
    or compile_commands.find_compile_commands_dir(normalized_root) ~= nil
end

local function get_workspace_root(client, bufnr)
  local current = vim.api.nvim_buf_is_valid(bufnr) and normalize_path(vim.api.nvim_buf_get_name(bufnr)) or nil
  local client_root = normalize_path(client.config.root_dir)

  if client.name == "clangd" or client.name == "ccls" then
    local project_root = compile_commands.find_project_root(current)
    if has_cpp_workspace_config(project_root) then
      return project_root
    end

    if has_cpp_workspace_config(client_root) then
      return client_root
    end

    return nil
  end

  return client_root or (current and vim.fs.dirname(current)) or normalize_path(vim.uv.cwd())
end

local function resolve_max_size()
  local max_size = DEFAULT_MAX_SIZE
  local snacks_ok, snacks = pcall(require, "snacks")
  if snacks_ok and snacks.config and snacks.config.get then
    local bigfile = snacks.config.get("bigfile", { size = max_size })
    if type(bigfile) == "table" and type(bigfile.size) == "number" and bigfile.size > 0 then
      max_size = bigfile.size
    end
  end
  return max_size
end

local function should_skip_relative_path(rel_path)
  local normalized = "/" .. rel_path:gsub("\\", "/")
  for _, fragment in ipairs(skip_path_fragments) do
    if normalized:find(fragment, 1, true) then
      return true
    end
  end
  if normalized:find "/cmake%-build[%w%-_]*/" then
    return true
  end

  local ext = rel_path:match "%.([^./\\]+)$"
  if ext and skip_extensions[ext:lower()] then
    return true
  end

  return false
end

local function get_attached_paths(client_id, current_path)
  local attached = {}
  if current_path then
    attached[current_path] = true
  end

  local client = vim.lsp.get_client_by_id(client_id)
  local open_bufs = client and vim.tbl_keys(client.attached_buffers) or {}
  for _, open_buf in ipairs(open_bufs) do
    if vim.api.nvim_buf_is_valid(open_buf) then
      local name = normalize_path(vim.api.nvim_buf_get_name(open_buf))
      if name then
        attached[name] = true
      end
    end
  end

  return attached
end

local function read_text_file(path, size)
  local fd = vim.uv.fs_open(path, "r", 438)
  if not fd then
    return nil
  end

  local content = size > 0 and vim.uv.fs_read(fd, size, 0) or ""
  vim.uv.fs_close(fd)
  if type(content) ~= "string" then
    return nil
  end

  if content:sub(1, 2048):find("\0", 1, true) ~= nil then
    return nil
  end

  return content
end

local function relative_to_root(fullpath, root)
  local norm_path = path_util.normalize(fullpath)
  local norm_root = path_util.normalize(root)
  if not norm_path or not norm_root then
    return nil
  end

  local cmp_path = path_util.compare_key(norm_path)
  local cmp_root = path_util.compare_key(norm_root)
  if cmp_path == cmp_root then
    return ""
  end

  if cmp_root == "/" then
    return norm_path:sub(1, 1) == "/" and norm_path:sub(2) or nil
  end

  if cmp_path:sub(1, #cmp_root + 1) == cmp_root .. "/" then
    return norm_path:sub(#norm_root + 2)
  end

  return nil
end

local function is_cpp_header(path)
  local ext = path:match "%.([^./\\]+)$"
  return ext ~= nil and cpp_header_extensions[ext:lower()] == true
end

local function collect_candidates_from_paths(root, fullpaths, target_filetypes, attached_paths, max_size, skip_headers)
  local candidates = {}

  for _, fullpath in ipairs(fullpaths) do
    local rel_path = relative_to_root(fullpath, root)
    if
      rel_path
      and rel_path ~= ""
      and not should_skip_relative_path(rel_path)
      and not (skip_headers and is_cpp_header(fullpath))
      and not attached_paths[fullpath]
    then
      local filetype = vim.filetype.match { filename = fullpath }
      if filetype and target_filetypes[filetype] then
        local stat = vim.uv.fs_stat(fullpath)
        if stat and stat.type == "file" and stat.size and stat.size <= max_size then
          table.insert(candidates, {
            path = fullpath,
            filetype = filetype,
            size = stat.size,
          })
        end
      end
    end
  end

  table.sort(candidates, function(a, b)
    if a.size ~= b.size then
      return a.size < b.size
    end
    return a.path < b.path
  end)

  return candidates
end

local function collect_target_files(root, git_root, rel_paths, target_filetypes, attached_paths, max_size, skip_headers)
  local fullpaths = {}

  for _, rel_path in ipairs(rel_paths) do
    if rel_path ~= "" and not should_skip_relative_path(rel_path) then
      local fullpath = normalize_path(git_root .. "/" .. rel_path)
      if fullpath and path_is_within(fullpath, root) then
        table.insert(fullpaths, fullpath)
      end
    end
  end

  return collect_candidates_from_paths(root, fullpaths, target_filetypes, attached_paths, max_size, skip_headers)
end

local function is_real_loaded_buffer(path)
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
      local name = normalize_path(vim.api.nvim_buf_get_name(bufnr))
      if name == path then
        return true
      end
    end
  end
  return false
end

-- Stream clangd candidates through a small concurrency window and immediately
-- didClose each synthetic file after its diagnostics arrive so clangd never
-- accumulates dozens of open disk PCH / preamble FDs or hundreds of MB of PCHs.
-- For files that reported diagnostics, suppress the single empty publishDiagnostics
-- clangd emits in response to didClose so Trouble / nvim-tree keep the results
-- until the user actually opens the file.
local function scan_clangd_candidates(client, candidates)
  if #candidates == 0 then
    return
  end

  stop_client_scan(client.id)

  local total = math.min(#candidates, MAX_FILES)
  local prev_handler = client.handlers["textDocument/publishDiagnostics"]
  local scan = {
    client = client,
    candidates = candidates,
    index = 1,
    scanned = 0,
    completed = 0,
    total = total,
    progress_token = "workspace-diagnostics:" .. client.id,
    progress_active = true,
    in_flight = {},
    in_flight_count = 0,
    suppress_empty_clear = {},
    prev_handler = prev_handler,
    handler_installed = true,
  }
  active_scans[client.id] = scan

  emit_lsp_progress(client.id, scan.progress_token, {
    kind = "begin",
    title = "Workspace diagnostics",
    message = string.format("0/%d", total),
    percentage = 0,
  })
  emit_lsp_progress(client.id, scan.progress_token, {
    kind = "report",
    message = string.format("0/%d", total),
    percentage = 0,
  })

  local pump

  local function report_progress()
    if not scan.progress_active or scan.total <= 0 then
      return
    end

    local percentage = math.floor(scan.completed * 100 / scan.total)
    emit_lsp_progress(client.id, scan.progress_token, {
      kind = "report",
      message = string.format("%d/%d", scan.completed, scan.total),
      percentage = percentage,
    })
  end

  local function is_exhausted()
    return scan.index > #scan.candidates or scan.scanned >= MAX_FILES
  end

  local function maybe_finish_scan()
    if active_scans[client.id] ~= scan then
      return
    end

    if is_exhausted() and scan.in_flight_count == 0 then
      finish_scan_progress(scan)
      if next(scan.suppress_empty_clear) == nil then
        stop_client_scan(client.id)
      end
    end
  end

  local function clear_suppression(uri)
    local entry = scan.suppress_empty_clear[uri]
    if not entry then
      return
    end
    scan.suppress_empty_clear[uri] = nil
    if entry.timer and not entry.timer:is_closing() then
      entry.timer:stop()
      entry.timer:close()
    end
  end

  local function finish_uri(uri, has_diagnostics)
    local item = scan.in_flight[uri]
    if not item then
      return
    end

    scan.in_flight[uri] = nil
    scan.in_flight_count = math.max(0, scan.in_flight_count - 1)
    scan.completed = math.min(scan.total, scan.completed + 1)
    if item.timer and not item.timer:is_closing() then
      item.timer:stop()
      item.timer:close()
    end

    if vim.lsp.get_client_by_id(client.id) ~= client or client:is_stopped() then
      stop_client_scan(client.id)
      loaded_clients[client.id] = nil
      return
    end

    report_progress()

    if not is_real_loaded_buffer(item.path) then
      if has_diagnostics then
        clear_suppression(uri)
        local timer = vim.uv.new_timer()
        scan.suppress_empty_clear[uri] = { path = item.path, timer = timer }
        timer:start(
          CLANGD_SUPPRESS_CLEAR_TIMEOUT_MS,
          0,
          vim.schedule_wrap(function()
            if active_scans[client.id] == scan then
              clear_suppression(uri)
              maybe_finish_scan()
            end
          end)
        )
      end

      notify_background(client, "textDocument/didClose", {
        textDocument = { uri = uri },
      })
    end

    vim.schedule(pump)
  end

  client.handlers["textDocument/publishDiagnostics"] = function(err, result, ctx, config)
    local uri = result and result.uri
    local diagnostics = result and result.diagnostics
    local is_empty = type(diagnostics) ~= "table" or #diagnostics == 0

    if active_scans[client.id] == scan and uri then
      local suppressed = scan.suppress_empty_clear[uri]
      if suppressed then
        clear_suppression(uri)
        if is_empty and not is_real_loaded_buffer(suppressed.path) then
          vim.schedule(maybe_finish_scan)
          return
        end
      end
    end

    local handler = prev_handler or vim.lsp.handlers["textDocument/publishDiagnostics"]
    local ret
    if handler then
      ret = handler(err, result, ctx, config)
    end

    if active_scans[client.id] == scan and uri and scan.in_flight[uri] then
      finish_uri(uri, not is_empty)
    end

    return ret
  end

  pump = function()
    if active_scans[client.id] ~= scan then
      return
    end

    if vim.lsp.get_client_by_id(client.id) ~= client or client:is_stopped() then
      stop_client_scan(client.id)
      loaded_clients[client.id] = nil
      return
    end

    while scan.in_flight_count < CLANGD_CONCURRENCY and scan.index <= #scan.candidates and scan.scanned < MAX_FILES do
      local entry = scan.candidates[scan.index]
      scan.index = scan.index + 1

      if not is_real_loaded_buffer(entry.path) then
        local content = read_text_file(entry.path, entry.size)
        if content ~= nil then
          local uri = uri_from_fname(entry.path)
          local timer = vim.uv.new_timer()
          scan.in_flight[uri] = { path = entry.path, timer = timer }
          scan.in_flight_count = scan.in_flight_count + 1
          scan.scanned = scan.scanned + 1

          timer:start(
            CLANGD_FILE_TIMEOUT_MS,
            0,
            vim.schedule_wrap(function()
              if active_scans[client.id] == scan then
                finish_uri(uri, false)
              end
            end)
          )

          notify_background(client, "textDocument/didOpen", {
            textDocument = {
              uri = uri,
              version = 0,
              text = content,
              languageId = entry.filetype,
            },
          })
        else
          scan.completed = math.min(scan.total, scan.completed + 1)
          report_progress()
        end
      else
        scan.completed = math.min(scan.total, scan.completed + 1)
        report_progress()
      end
    end

    maybe_finish_scan()
  end

  vim.schedule(pump)
end

local function notify_candidates_batched(client, candidates)
  if client.name == "clangd" then
    scan_clangd_candidates(client, candidates)
    return
  end

  local total = math.min(#candidates, MAX_FILES)
  if total == 0 then
    return
  end

  local progress_token = "workspace-diagnostics:" .. client.id
  local index = 1
  local sent = 0

  emit_lsp_progress(client.id, progress_token, {
    kind = "begin",
    title = "Workspace diagnostics",
    message = string.format("0/%d", total),
    percentage = 0,
  })

  local function send_batch()
    if vim.lsp.get_client_by_id(client.id) ~= client or client:is_stopped() then
      loaded_clients[client.id] = nil
      return
    end

    local processed = 0
    while index <= #candidates and sent < MAX_FILES and processed < BATCH_SIZE do
      local entry = candidates[index]
      index = index + 1
      processed = processed + 1

      if not is_real_loaded_buffer(entry.path) then
        local content = read_text_file(entry.path, entry.size)
        if content ~= nil then
          notify_background(client, "textDocument/didOpen", {
            textDocument = {
              uri = uri_from_fname(entry.path),
              version = 0,
              text = content,
              languageId = entry.filetype,
            },
          })
          sent = sent + 1
        end
      end
    end

    local done = math.min(index - 1, total)
    emit_lsp_progress(client.id, progress_token, {
      kind = "report",
      message = string.format("%d/%d", done, total),
      percentage = math.floor(done * 100 / total),
    })

    if index <= #candidates and sent < MAX_FILES then
      vim.schedule(send_batch)
    else
      emit_lsp_progress(client.id, progress_token, {
        kind = "end",
        message = string.format("%d/%d", done, total),
      })
    end
  end

  vim.schedule(send_batch)
end

function M.populate_workspace_diagnostics(client, bufnr)
  if not client or loaded_clients[client.id] or skip_clients[client.name] then
    return
  end

  if not client:supports_method "textDocument/didOpen" then
    return
  end

  local filetypes = client.config.filetypes
  if type(filetypes) ~= "table" or vim.tbl_isempty(filetypes) then
    return
  end

  local root = get_workspace_root(client, bufnr)
  if not root then
    return
  end

  local target_filetypes = {}
  for _, ft in ipairs(filetypes) do
    target_filetypes[ft] = true
  end

  loaded_clients[client.id] = true
  local current = vim.api.nvim_buf_is_valid(bufnr) and normalize_path(vim.api.nvim_buf_get_name(bufnr)) or nil

  -- When clangd has a compile_commands.json, only pre-open translation units
  -- listed in it; never spray non-compiled templates or standalone headers.
  if client.name == "clangd" then
    local cc_path = compile_commands.get_client_compile_commands_path(client)
    if not cc_path then
      local cc_dir = compile_commands.find_compile_commands_dir(root)
      cc_path = cc_dir and (cc_dir .. "/compile_commands.json") or nil
    end

    local cc_files = compile_commands.read_source_files(cc_path)
    if cc_files ~= nil then
      vim.schedule(function()
        if vim.lsp.get_client_by_id(client.id) ~= client or client:is_stopped() then
          loaded_clients[client.id] = nil
          return
        end

        local attached_paths = get_attached_paths(client.id, current)
        local max_size = resolve_max_size()
        local candidates =
          collect_candidates_from_paths(root, cc_files, target_filetypes, attached_paths, max_size, true)
        notify_candidates_batched(client, candidates)
      end)
      return
    end
  end

  local skip_headers = client.name == "clangd"

  local function schedule_candidates(repo_root, rel_paths)
    vim.schedule(function()
      if vim.lsp.get_client_by_id(client.id) ~= client or client:is_stopped() then
        loaded_clients[client.id] = nil
        return
      end

      local attached_paths = get_attached_paths(client.id, current)
      local max_size = resolve_max_size()
      local candidates =
        collect_target_files(root, repo_root, rel_paths, target_filetypes, attached_paths, max_size, skip_headers)
      notify_candidates_batched(client, candidates)
    end)
  end

  local function scan_jj_files()
    if vim.fn.executable "jj" ~= 1 then
      return
    end

    -- Fall back to Jujutsu for non-colocated (.jj without .git) workspaces.
    vim.system({ "jj", "--ignore-working-copy", "root" }, { cwd = root, text = true }, function(jj_res)
      if jj_res.code ~= 0 then
        return
      end

      local jj_root = normalize_path(vim.trim(jj_res.stdout or ""))
      if not jj_root then
        return
      end

      vim.system(
        { "jj", "--ignore-working-copy", "file", "list", "-T", 'path ++ "\\0"', "--", "." },
        { cwd = root, text = false },
        function(ls_res)
          if ls_res.code ~= 0 then
            return
          end

          local rel_paths = vim.split(ls_res.stdout or "", "\0", { plain = true, trimempty = true })
          schedule_candidates(jj_root, rel_paths)
        end
      )
    end)
  end

  vim.system({ "git", "-C", root, "rev-parse", "--show-toplevel" }, { text = true }, function(rev_res)
    if rev_res.code ~= 0 then
      scan_jj_files()
      return
    end

    local git_root = normalize_path(vim.trim(rev_res.stdout or ""))
    if not git_root then
      scan_jj_files()
      return
    end

    vim.system({ "git", "-C", root, "ls-files", "-z", "--full-name", "--", "." }, { text = false }, function(ls_res)
      if ls_res.code ~= 0 then
        return
      end

      local rel_paths = vim.split(ls_res.stdout or "", "\0", { plain = true, trimempty = true })
      schedule_candidates(git_root, rel_paths)
    end)
  end)
end

return M
