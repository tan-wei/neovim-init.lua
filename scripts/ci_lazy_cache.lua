local uv = vim.uv

local NATIVE_EXTENSIONS = {
  a = true,
  dll = true,
  dylib = true,
  exe = true,
  lib = true,
  node = true,
  o = true,
  obj = true,
  pyd = true,
  so = true,
}

local SKIP_MAGIC_EXTENSIONS = {
  c = true,
  cc = true,
  class = true,
  conf = true,
  cpp = true,
  css = true,
  csv = true,
  fnl = true,
  gif = true,
  go = true,
  h = true,
  hpp = true,
  html = true,
  ico = true,
  ini = true,
  jar = true,
  jpeg = true,
  jpg = true,
  js = true,
  json = true,
  jsonc = true,
  jsx = true,
  lock = true,
  lua = true,
  md = true,
  mdx = true,
  mjs = true,
  otf = true,
  pdf = true,
  png = true,
  py = true,
  rb = true,
  rs = true,
  scm = true,
  scss = true,
  sh = true,
  svg = true,
  toml = true,
  ts = true,
  tsx = true,
  ttf = true,
  txt = true,
  vim = true,
  webp = true,
  woff = true,
  woff2 = true,
  xml = true,
  yaml = true,
  yml = true,
  zip = true,
  zsh = true,
}

local MAGIC_PREFIXES = {
  [string.char(0x7f, 0x45, 0x4c, 0x46)] = "ELF",
  [string.char(0xfe, 0xed, 0xfa, 0xce)] = "Mach-O",
  [string.char(0xfe, 0xed, 0xfa, 0xcf)] = "Mach-O",
  [string.char(0xce, 0xfa, 0xed, 0xfe)] = "Mach-O",
  [string.char(0xcf, 0xfa, 0xed, 0xfe)] = "Mach-O",
}

local MACHO_FAT_MAGIC = string.char(0xca, 0xfe, 0xba, 0xbe)

local function file_extension(name)
  local ext = name:match "%.([^./\\]+)$"
  return ext and ext:lower() or nil
end

local function detect_binary_magic(path)
  local fh = io.open(path, "rb")
  if not fh then
    return nil
  end

  local header = fh:read(8)
  if not header or #header < 4 then
    fh:close()
    return nil
  end

  local prefix4 = header:sub(1, 4)
  if MAGIC_PREFIXES[prefix4] then
    fh:close()
    return MAGIC_PREFIXES[prefix4]
  end

  if prefix4 == MACHO_FAT_MAGIC and #header >= 8 then
    local b1, b2, b3, b4 = header:byte(5, 8)
    local nfat = ((b1 * 256 + b2) * 256 + b3) * 256 + b4
    fh:close()
    if nfat >= 1 and nfat <= 20 then
      return "Mach-O-Fat"
    end
    return nil
  end

  if header:sub(1, 2) == "MZ" then
    fh:seek("set", 0x3c)
    local offset_bytes = fh:read(4)
    if offset_bytes and #offset_bytes == 4 then
      local o1, o2, o3, o4 = offset_bytes:byte(1, 4)
      local pe_offset = o1 + o2 * 256 + o3 * 65536 + o4 * 16777216
      if pe_offset >= 0 and pe_offset < 1048576 then
        fh:seek("set", pe_offset)
        local sig = fh:read(4)
        if sig == "PE\0\0" then
          fh:close()
          return "PE"
        end
      end
    end
  end

  fh:close()
  return nil
end

---@param plugin_dir string
---@return string|nil reason
local function detect_native_reason(plugin_dir)
  local stack = { { dir = plugin_dir, rel = "" } }

  while #stack > 0 do
    local current = table.remove(stack)
    local fs = uv.fs_scandir(current.dir)
    if fs then
      while true do
        local name, entry_type = uv.fs_scandir_next(fs)
        if not name then
          break
        end

        if name ~= ".git" then
          local full_path = vim.fs.joinpath(current.dir, name)
          local rel_path = current.rel == "" and name or (current.rel .. "/" .. name)

          if not entry_type then
            local lstat = uv.fs_lstat(full_path)
            entry_type = lstat and lstat.type or nil
          end

          if entry_type == "directory" then
            if name == "node_modules" then
              return "dir:" .. rel_path
            end
            if (name == "release" or name == "debug") and (current.rel == "target" or current.rel:match "/target$") then
              return "dir:" .. rel_path
            end
            table.insert(stack, { dir = full_path, rel = rel_path })
          elseif entry_type == "file" then
            local ext = file_extension(name)
            if ext and NATIVE_EXTENSIONS[ext] then
              return "ext:" .. rel_path
            end
            if not (ext and SKIP_MAGIC_EXTENSIONS[ext]) then
              local magic = detect_binary_magic(full_path)
              if magic then
                return magic .. ":" .. rel_path
              end
            end
          end
        end
      end
    end
  end

  return nil
end

local function list_child_dirs(root)
  local dirs = {}
  local fs = uv.fs_scandir(root)
  if not fs then
    return dirs
  end

  while true do
    local name, entry_type = uv.fs_scandir_next(fs)
    if not name then
      break
    end
    local full_path = vim.fs.joinpath(root, name)
    if not entry_type then
      local lstat = uv.fs_lstat(full_path)
      entry_type = lstat and lstat.type or nil
    end
    if entry_type == "directory" then
      table.insert(dirs, { name = name, path = full_path })
    end
  end

  table.sort(dirs, function(a, b)
    return a.name:lower() < b.name:lower()
  end)
  return dirs
end

local function move_dir(src, dst)
  if uv.fs_lstat(dst) then
    vim.fn.delete(dst, "rf")
  end
  local ok = uv.fs_rename(src, dst)
  if ok then
    return
  end

  -- Cross-device fallback (EXDEV): copy preserving symlinks/permissions then remove source.
  local result = vim.system({ "cp", "-a", src, dst }, { text = true }):wait()
  if result.code ~= 0 then
    error(string.format("Failed to move %s -> %s: %s", src, dst, result.stderr or ""))
  end
  vim.fn.delete(src, "rf")
end

local function read_file_trimmed(path)
  local fh = io.open(path, "rb")
  if not fh then
    return nil
  end
  local content = fh:read "*a"
  fh:close()
  if not content then
    return nil
  end
  return (content:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function read_git_head(plugin_dir)
  local git_dir = vim.fs.joinpath(plugin_dir, ".git")
  local head = read_file_trimmed(vim.fs.joinpath(git_dir, "HEAD"))
  if not head or head == "" then
    return "nogit"
  end

  local ref = head:match "^ref:%s*(.+)$"
  if not ref then
    return head
  end

  local loose = read_file_trimmed(vim.fs.joinpath(git_dir, ref))
  if loose and loose ~= "" then
    return loose
  end

  local packed = read_file_trimmed(vim.fs.joinpath(git_dir, "packed-refs"))
  if packed then
    for line in packed:gmatch "[^\r\n]+" do
      if line:sub(1, 1) ~= "#" and line:sub(1, 1) ~= "^" then
        local sha, name = line:match "^(%S+)%s+(.+)$"
        if sha and name == ref then
          return sha
        end
      end
    end
  end

  return ref
end

local function native_artifact_signature(plugin_dir)
  local items = {}
  local stack = { { dir = plugin_dir, rel = "" } }

  while #stack > 0 do
    local current = table.remove(stack)
    local fs = uv.fs_scandir(current.dir)
    if fs then
      while true do
        local name, entry_type = uv.fs_scandir_next(fs)
        if not name then
          break
        end
        if name ~= ".git" and name ~= "node_modules" then
          local full_path = vim.fs.joinpath(current.dir, name)
          local rel_path = current.rel == "" and name or (current.rel .. "/" .. name)
          if not entry_type then
            local lstat = uv.fs_lstat(full_path)
            entry_type = lstat and lstat.type or nil
          end
          if entry_type == "directory" then
            if name ~= "build" and name ~= "deps" and name ~= ".fingerprint" and name ~= "incremental" then
              table.insert(stack, { dir = full_path, rel = rel_path })
            end
          elseif entry_type == "file" then
            local ext = file_extension(name)
            local in_target_release = current.rel == "target/release" or current.rel:match "/target/release$" ~= nil
            local in_bin = current.rel == "bin" or current.rel:match "/bin$" ~= nil
            if (ext and NATIVE_EXTENSIONS[ext]) or in_target_release or in_bin then
              local stat = uv.fs_stat(full_path)
              table.insert(items, string.format("%s=%d", rel_path, stat and stat.size or 0))
            end
          end
        end
      end
    end
  end

  table.sort(items)
  return table.concat(items, ",")
end

local function cmd_fingerprint(lazy_dir, prefix)
  local native_lines = {}
  local shared_lines = {}

  for _, entry in ipairs(list_child_dirs(lazy_dir)) do
    local head = read_git_head(entry.path)
    local reason = detect_native_reason(entry.path)
    if reason then
      local sig = native_artifact_signature(entry.path)
      table.insert(native_lines, string.format("%s=%s|%s|%s", entry.name, head, reason, sig))
    else
      table.insert(shared_lines, string.format("%s=%s", entry.name, head))
    end
  end

  local native_hash = #native_lines > 0 and vim.fn.sha256(table.concat(native_lines, "\n")) or "empty"
  local shared_hash = #shared_lines > 0 and vim.fn.sha256(table.concat(shared_lines, "\n")) or "empty"
  local p = (prefix and prefix ~= "") and (prefix .. "_") or ""

  print(string.format("%snative_hash=%s", p, native_hash))
  print(string.format("%sshared_hash=%s", p, shared_hash))
  print(string.format("%snative_count=%d", p, #native_lines))
  print(string.format("%sshared_count=%d", p, #shared_lines))
end

local function cmd_classify(lazy_dir)
  local native = {}
  local shared = {}

  for _, entry in ipairs(list_child_dirs(lazy_dir)) do
    local reason = detect_native_reason(entry.path)
    if reason then
      table.insert(native, { name = entry.name, reason = reason })
    else
      table.insert(shared, entry.name)
    end
  end

  print(string.format("Platform-native plugins (%d):", #native))
  for _, item in ipairs(native) do
    print(string.format("  - %s (%s)", item.name, item.reason))
  end
  print(string.format("Shared pure plugins: %d", #shared))
end

local function cmd_unpack(src_dir, lazy_dir)
  if not uv.fs_stat(src_dir) then
    return
  end

  vim.fn.mkdir(lazy_dir, "p")
  local count = 0
  for _, entry in ipairs(list_child_dirs(src_dir)) do
    move_dir(entry.path, vim.fs.joinpath(lazy_dir, entry.name))
    count = count + 1
  end
  print(string.format("Unpacked %d plugin(s) from %s -> %s", count, src_dir, lazy_dir))
end

local function cmd_stage(lazy_dir, native_stage_dir, shared_stage_dir)
  local stage_native = native_stage_dir and native_stage_dir ~= "" and native_stage_dir ~= "-"
  local stage_shared = shared_stage_dir and shared_stage_dir ~= "" and shared_stage_dir ~= "-"

  if stage_native then
    vim.fn.delete(native_stage_dir, "rf")
    vim.fn.mkdir(native_stage_dir, "p")
  end
  if stage_shared then
    vim.fn.delete(shared_stage_dir, "rf")
    vim.fn.mkdir(shared_stage_dir, "p")
  end

  local native = {}
  local shared_count = 0

  for _, entry in ipairs(list_child_dirs(lazy_dir)) do
    local reason = detect_native_reason(entry.path)
    if reason then
      table.insert(native, { name = entry.name, reason = reason })
      if stage_native then
        move_dir(entry.path, vim.fs.joinpath(native_stage_dir, entry.name))
      end
    else
      shared_count = shared_count + 1
      if stage_shared then
        move_dir(entry.path, vim.fs.joinpath(shared_stage_dir, entry.name))
      end
    end
  end

  print(string.format("Classified %d platform-native plugin(s) and %d shared plugin(s):", #native, shared_count))
  for _, item in ipairs(native) do
    print(string.format("  - [native] %s (%s)", item.name, item.reason))
  end
end

local action = _G.arg and _G.arg[1]
if action == "classify" then
  assert(_G.arg[2], "Usage: classify <lazy_dir>")
  cmd_classify(_G.arg[2])
elseif action == "fingerprint" then
  assert(_G.arg[2], "Usage: fingerprint <lazy_dir> [prefix]")
  cmd_fingerprint(_G.arg[2], _G.arg[3])
elseif action == "unpack" then
  assert(_G.arg[2] and _G.arg[3], "Usage: unpack <src_dir> <lazy_dir>")
  cmd_unpack(_G.arg[2], _G.arg[3])
elseif action == "stage" then
  assert(_G.arg[2] and _G.arg[3], "Usage: stage <lazy_dir> <native_stage_dir> [shared_stage_dir]")
  cmd_stage(_G.arg[2], _G.arg[3], _G.arg[4])
else
  error("Unknown action: " .. tostring(action))
end
