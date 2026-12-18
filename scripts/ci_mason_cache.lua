local uv = vim.uv

local function read_file(path)
  local fh = io.open(path, "rb")
  if not fh then
    return nil
  end
  local content = fh:read "*a"
  fh:close()
  return content
end

local function list_packages(mason_dir)
  local packages_dir = vim.fs.joinpath(mason_dir, "packages")
  local names = {}
  local fs = uv.fs_scandir(packages_dir)
  if not fs then
    return names
  end

  while true do
    local name, entry_type = uv.fs_scandir_next(fs)
    if not name then
      break
    end
    local full_path = vim.fs.joinpath(packages_dir, name)
    if not entry_type then
      local lstat = uv.fs_lstat(full_path)
      entry_type = lstat and lstat.type or nil
    end
    if entry_type == "directory" then
      table.insert(names, name)
    end
  end

  table.sort(names)
  return names
end

local function package_version_id(mason_dir, name)
  local receipt_path = vim.fs.joinpath(mason_dir, "packages", name, "mason-receipt.json")
  local raw = read_file(receipt_path)
  if not raw or raw == "" then
    return "no-receipt"
  end

  local ok, data = pcall(vim.json.decode, raw)
  if not ok or type(data) ~= "table" then
    return vim.fn.sha256(raw)
  end

  local source = type(data.source) == "table" and data.source or nil
  local id = source and source.id or nil
  if type(id) == "string" and id ~= "" then
    return id
  end

  local raw_source = source and type(source.raw) == "table" and source.raw or nil
  local raw_id = raw_source and raw_source.id or nil
  if type(raw_id) == "string" and raw_id ~= "" then
    return raw_id
  end

  return vim.fn.sha256(raw)
end

local function cmd_fingerprint(mason_dir, prefix)
  local lines = {}
  for _, name in ipairs(list_packages(mason_dir)) do
    table.insert(lines, string.format("%s=%s", name, package_version_id(mason_dir, name)))
  end

  local hash = #lines > 0 and vim.fn.sha256(table.concat(lines, "\n")) or "empty"
  local p = (prefix and prefix ~= "") and (prefix .. "_") or ""
  print(string.format("%shash=%s", p, hash))
  print(string.format("%scount=%d", p, #lines))
end

local action = _G.arg and _G.arg[1]
if action == "fingerprint" then
  assert(_G.arg[2], "Usage: fingerprint <mason_dir> [prefix]")
  cmd_fingerprint(_G.arg[2], _G.arg[3])
else
  error("Unknown action: " .. tostring(action))
end
