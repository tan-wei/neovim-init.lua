local compile_commands = require "util.compile_commands"

---@type table<string, any>
local M = {}

local MAX_FILES = 250
local DEFAULT_MAX_SIZE = 1.5 * 1024 * 1024
local BATCH_SIZE = 10
local uri_from_fname = (vim.uri and vim.uri.from_fname) or vim.uri_from_fname

local loaded_clients = {}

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
      loaded_clients[client_id] = nil
      return
    end

    local buffers = vim.lsp.get_buffers_by_client_id(client_id)
    if #buffers == 0 or (#buffers == 1 and buffers[1] == args.buf) then
      loaded_clients[client_id] = nil
    end
  end,
})

local function normalize_path(path)
  if not path or path == "" then
    return nil
  end

  return vim.fs.normalize(path)
end

local function path_is_within(path, parent)
  if not path or not parent then
    return false
  end

  return path == parent or path:sub(1, #parent + 1) == parent .. "/"
end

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

  for _, open_buf in ipairs(vim.lsp.get_buffers_by_client_id(client_id)) do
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
  if not fullpath or not root then
    return nil
  end

  if fullpath == root then
    return ""
  end

  if fullpath:sub(1, #root + 1) == root .. "/" then
    return fullpath:sub(#root + 2)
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

local function notify_candidates_batched(client, candidates)
  local index = 1
  local sent = 0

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

      local existing_buf = vim.fn.bufnr(entry.path)
      if existing_buf == -1 or not vim.api.nvim_buf_is_loaded(existing_buf) then
        local content = read_text_file(entry.path, entry.size)
        if content ~= nil then
          client:notify("textDocument/didOpen", {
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

    if index <= #candidates and sent < MAX_FILES then
      vim.schedule(send_batch)
    end
  end

  if #candidates > 0 then
    vim.schedule(send_batch)
  end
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

  vim.system({ "git", "-C", root, "rev-parse", "--show-toplevel" }, { text = true }, function(rev_res)
    if rev_res.code ~= 0 then
      return
    end

    local git_root = normalize_path(vim.trim(rev_res.stdout or ""))
    if not git_root then
      return
    end

    vim.system({ "git", "-C", root, "ls-files", "-z", "--full-name", "--", "." }, { text = false }, function(ls_res)
      if ls_res.code ~= 0 then
        return
      end

      local rel_paths = vim.split(ls_res.stdout or "", "\0", { plain = true, trimempty = true })
      vim.schedule(function()
        if vim.lsp.get_client_by_id(client.id) ~= client or client:is_stopped() then
          loaded_clients[client.id] = nil
          return
        end

        local attached_paths = get_attached_paths(client.id, current)
        local max_size = resolve_max_size()
        local candidates =
          collect_target_files(root, git_root, rel_paths, target_filetypes, attached_paths, max_size, skip_headers)
        notify_candidates_batched(client, candidates)
      end)
    end)
  end)
end

return M
