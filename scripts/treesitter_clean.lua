--- Treesitter Stale Parser & Query Cleaner
---
--- Removes installed treesitter artifacts (parsers, queries, and parser-info
--- revision files) for languages that are no longer provided by upstream
--- nvim-treesitter (or marked unsupported / tier 4), while preserving every
--- valid installed parser — including parsers not listed in
--- `user.treesitter_parsers` and custom parsers registered via `User TSUpdate`.
---
--- Also repairs missing `parser-info/<lang>.revision` files for valid installed
--- parsers so `:TSUpdate` cannot crash on `util.read_file` when checking
--- revisions.
---
--- Usage:
---   just treesitter-clean
---   nvim --headless --cmd "{{bootstrap_preinit}}" "+lua dofile('scripts/treesitter_clean.lua').run()" +qa!

local M = {}

---@param dir string
---@return string[]
local function list_dir_entries(dir)
  local stat = vim.uv.fs_stat(dir)
  if not stat or stat.type ~= "directory" then
    return {}
  end

  local entries = {}
  for name in vim.fs.dir(dir) do
    table.insert(entries, name)
  end
  table.sort(entries)
  return entries
end

--- Remove a file, symlink/junction, or directory recursively without ever
--- following symlinks or Windows NTFS directory junctions.
---@param path string
---@return boolean ok
---@return string? err
local function remove_path(path)
  local stat = vim.uv.fs_lstat(path)
  if not stat then
    return true
  end

  if stat.type == "link" then
    local ok, err = vim.uv.fs_unlink(path)
    if ok then
      return true
    end
    -- On Windows, directory symlinks / NTFS junctions may require rmdir.
    local rmdir_ok = vim.uv.fs_rmdir(path)
    if rmdir_ok then
      return true
    end
    if vim.fn.delete(path, "rf") == 0 then
      return true
    end
    return false, err or ("failed to remove link: " .. path)
  end

  if stat.type == "directory" then
    for _, child in ipairs(list_dir_entries(path)) do
      local ok, err = remove_path(vim.fs.joinpath(path, child))
      if not ok then
        return false, err
      end
    end
    local ok, err = vim.uv.fs_rmdir(path)
    if not ok then
      return false, err or ("failed to remove directory: " .. path)
    end
    return true
  end

  local ok, err = vim.uv.fs_unlink(path)
  if not ok then
    -- On Windows, read-only files can fail unlink until made writable.
    pcall(vim.uv.fs_chmod, path, 438) -- 0666
    ok, err = vim.uv.fs_unlink(path)
  end
  if not ok then
    return false, err or ("failed to remove file: " .. path)
  end
  return true
end

--- Load the authoritative set of valid parsers from nvim-treesitter (including
--- custom parsers registered via `User TSUpdate` autocmds).
---@return table<string, table>? known
---@return string? err
local function get_known_parsers()
  package.loaded["nvim-treesitter.parsers"] = nil
  local ok, parsers = pcall(require, "nvim-treesitter.parsers")
  if not ok or type(parsers) ~= "table" then
    return nil, "Could not load nvim-treesitter.parsers (is nvim-treesitter installed?)"
  end

  pcall(vim.api.nvim_exec_autocmds, "User", { pattern = "TSUpdate" })

  local known = {}
  local count = 0
  for name, spec in pairs(parsers) do
    if type(name) == "string" and type(spec) == "table" and spec.tier ~= 4 then
      known[name] = spec
      count = count + 1
    end
  end

  if count == 0 then
    return nil, "nvim-treesitter.parsers is empty; refusing to clean to avoid deleting valid parsers"
  end

  return known
end

---@return string
local function get_install_base_dir()
  local ok, config = pcall(require, "nvim-treesitter.config")
  if ok and type(config.get_install_dir) == "function" then
    local ok_dir, dir = pcall(config.get_install_dir, "")
    if ok_dir and type(dir) == "string" and dir ~= "" then
      return vim.fs.normalize(dir)
    end
  end
  return vim.fs.normalize(vim.fs.joinpath(vim.fn.stdpath "data", "site"))
end

---@param path string
---@return boolean ok
---@return string? err
local function create_empty_file(path)
  if vim.uv.fs_lstat(path) then
    local ok, err = remove_path(path)
    if not ok then
      return false, err
    end
  end

  local file, err = io.open(path, "wb")
  if not file then
    return false, err or ("failed to create file: " .. path)
  end
  file:close()
  return true
end

---@param items { lang: string, path: string }[]
---@return string[]
local function unique_langs(items)
  local seen = {}
  local langs = {}
  for _, item in ipairs(items) do
    if not seen[item.lang] then
      seen[item.lang] = true
      table.insert(langs, item.lang)
    end
  end
  table.sort(langs)
  return langs
end

---@class TreesitterCleanOpts
---@field dry_run? boolean
---@field install_dir? string
---@field known_parsers? table<string, table>

---@class TreesitterCleanResult
---@field install_dir string
---@field dry_run boolean
---@field removed_parsers { lang: string, path: string }[]
---@field removed_queries { lang: string, path: string }[]
---@field removed_parser_info { lang: string, path: string }[]
---@field removed_languages string[]
---@field repaired_revisions string[]
---@field kept_count integer
---@field errors { path: string, err: string }[]

---@param opts? TreesitterCleanOpts
---@return TreesitterCleanResult? result
---@return string? err
function M.clean(opts)
  opts = opts or {}
  local dry_run = opts.dry_run == true

  local known_parsers = opts.known_parsers
  if known_parsers == nil then
    local err
    known_parsers, err = get_known_parsers()
    if not known_parsers then
      return nil, err
    end
  elseif next(known_parsers) == nil then
    return nil, "known_parsers is empty; refusing to clean to avoid deleting valid parsers"
  end

  local base_dir = opts.install_dir and vim.fs.normalize(opts.install_dir) or get_install_base_dir()
  local parser_dir = vim.fs.joinpath(base_dir, "parser")
  local queries_dir = vim.fs.joinpath(base_dir, "queries")
  local parser_info_dir = vim.fs.joinpath(base_dir, "parser-info")

  local result = {
    install_dir = base_dir,
    dry_run = dry_run,
    removed_parsers = {},
    removed_queries = {},
    removed_parser_info = {},
    removed_languages = {},
    repaired_revisions = {},
    kept_count = 0,
    errors = {},
  }

  local removed_set = {}
  local remaining_installed = {}

  -- 1) Clean stale parser binaries / stray files under <install_dir>/parser/
  --    Matches nvim-treesitter.config.get_installed()'s `fnamemodify(f, ':r')`
  --    so .so, .dll, .dylib, leftover temp files, and OS junk (.DS_Store) are
  --    all handled identically across Linux, macOS, and Windows.
  for _, name in ipairs(list_dir_entries(parser_dir)) do
    local lang = vim.fn.fnamemodify(name, ":r")
    if not known_parsers[lang] then
      local path = vim.fs.joinpath(parser_dir, name)
      local ok, err = true, nil
      if not dry_run then
        ok, err = remove_path(path)
      end
      if ok then
        table.insert(result.removed_parsers, { lang = lang, path = path })
        removed_set[lang] = true
      else
        table.insert(result.errors, { path = path, err = tostring(err) })
      end
    else
      remaining_installed[lang] = true
    end
  end

  -- 2) Clean stale query symlinks, Windows junctions, dirs, or stray files
  --    under <install_dir>/queries/
  for _, name in ipairs(list_dir_entries(queries_dir)) do
    if not known_parsers[name] then
      local path = vim.fs.joinpath(queries_dir, name)
      local ok, err = true, nil
      if not dry_run then
        ok, err = remove_path(path)
      end
      if ok then
        table.insert(result.removed_queries, { lang = name, path = path })
        removed_set[name] = true
      else
        table.insert(result.errors, { path = path, err = tostring(err) })
      end
    else
      remaining_installed[name] = true
    end
  end

  -- 3) Clean stale revision metadata under <install_dir>/parser-info/
  for _, name in ipairs(list_dir_entries(parser_info_dir)) do
    local lang = name:match "^(.+)%.revision$"
    if lang and not known_parsers[lang] then
      local path = vim.fs.joinpath(parser_info_dir, name)
      local ok, err = true, nil
      if not dry_run then
        ok, err = remove_path(path)
      end
      if ok then
        table.insert(result.removed_parser_info, { lang = lang, path = path })
        removed_set[lang] = true
      else
        table.insert(result.errors, { path = path, err = tostring(err) })
      end
    end
  end

  -- 4) Ensure every remaining valid installed parser that tracks a revision has
  --    a readable parser-info/<lang>.revision file so `:TSUpdate` (which calls
  --    `assert(io.open(...))` in nvim-treesitter.util.read_file) never crashes.
  local remaining_list = vim.tbl_keys(remaining_installed)
  table.sort(remaining_list)
  result.kept_count = #remaining_list

  for _, lang in ipairs(remaining_list) do
    local spec = known_parsers[lang]
    if type(spec) == "table" and type(spec.install_info) == "table" and spec.install_info.revision ~= nil then
      local rev_path = vim.fs.joinpath(parser_info_dir, lang .. ".revision")
      if not vim.uv.fs_stat(rev_path) then
        local ok, err = true, nil
        if not dry_run then
          vim.fn.mkdir(parser_info_dir, "p")
          ok, err = create_empty_file(rev_path)
        end
        if ok then
          table.insert(result.repaired_revisions, lang)
        else
          table.insert(result.errors, { path = rev_path, err = tostring(err) })
        end
      end
    end
  end

  result.removed_languages = vim.tbl_keys(removed_set)
  table.sort(result.removed_languages)

  return result
end

---@param result TreesitterCleanResult
function M.print_summary(result)
  local prefix = result.dry_run and "[dry-run] " or ""
  print(string.format("%sTreesitter Clean (%s)", prefix, result.install_dir))

  local did_work = false

  if #result.removed_parsers > 0 then
    did_work = true
    local langs = unique_langs(result.removed_parsers)
    print(string.format("  Removed stale parsers (%d): %s", #result.removed_parsers, table.concat(langs, ", ")))
  end

  if #result.removed_queries > 0 then
    did_work = true
    local langs = unique_langs(result.removed_queries)
    print(string.format("  Removed stale queries (%d): %s", #result.removed_queries, table.concat(langs, ", ")))
  end

  if #result.removed_parser_info > 0 then
    did_work = true
    local langs = unique_langs(result.removed_parser_info)
    print(string.format("  Removed stale parser-info (%d): %s", #result.removed_parser_info, table.concat(langs, ", ")))
  end

  if #result.repaired_revisions > 0 then
    did_work = true
    print(
      string.format(
        "  Repaired missing revision files (%d): %s",
        #result.repaired_revisions,
        table.concat(result.repaired_revisions, ", ")
      )
    )
  end

  if not did_work and #result.errors == 0 then
    print(string.format("  Already clean (kept %d valid installed languages).", result.kept_count))
  else
    print(string.format("  Kept valid installed languages: %d", result.kept_count))
  end

  if #result.errors > 0 then
    for _, item in ipairs(result.errors) do
      print(string.format("  ERROR: %s (%s)", item.path, item.err))
    end
    print "  Hint: Close other running Neovim instances and re-run `just treesitter-clean`."
  end
end

---@param opts? TreesitterCleanOpts
function M.run(opts)
  local result, err = M.clean(opts)
  if not result then
    print("ERROR: " .. tostring(err))
    os.exit(1)
  end

  M.print_summary(result)

  if #result.errors > 0 then
    os.exit(1)
  end

  os.exit(0)
end

return M
