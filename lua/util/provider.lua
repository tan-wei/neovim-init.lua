local M = {}

---@type table<string, boolean>
local tracked_executables = {}

---@param executable? string
local function record_executable(executable)
  if type(executable) == "string" and executable ~= "" then
    tracked_executables[executable] = true
  end
end

---@param executable? string
---@param opts? { track?: boolean }
---@return boolean
M.executable_exist = function(executable, opts)
  if type(executable) ~= "string" or executable == "" then
    return false
  end
  if not opts or opts.track ~= false then
    record_executable(executable)
  end
  return vim.fn.executable(executable) == 1
end

---@param executable? string
---@param opts? { track?: boolean }
---@return string?
M.executable_path = function(executable, opts)
  if not M.executable_exist(executable, opts) then
    return nil
  end
  local path = vim.fn.exepath(executable)
  return path ~= "" and path or nil
end

---@param candidates string[]
---@return string?
M.first_executable = function(candidates)
  for _, bin in ipairs(candidates) do
    if M.executable_exist(bin) then
      return bin
    end
  end
  return nil
end

--- Return a sorted list of all executables probed through `util.provider` in
--- the current Neovim session.
---@return string[]
M.tracked_executables = function()
  local list = vim.tbl_keys(tracked_executables)
  table.sort(list)
  return list
end

M.image_protocol_support = function()
  return require("util.client").supports_image_protocol()
end

M.kitty_graphics_support = function()
  return require("util.client").supports_kitty_graphics()
end

---@type table<string, boolean>
local sqlite_support_cache = {}

---@return string|nil
local function resolve_sqlite_clib_path()
  local explicit = vim.g.sqlite_clib_path or vim.uv.os_getenv "LIBSQLITE"
  if type(explicit) == "string" and explicit ~= "" then
    return explicit
  end

  local uname = vim.uv.os_uname()
  if uname.sysname == "Linux" then
    local linux_paths = {
      "/usr/lib/x86_64-linux-gnu/libsqlite3.so",
      "/usr/lib/x86_64-linux-gnu/libsqlite3.so.0",
      "/usr/lib64/libsqlite3.so",
      "/usr/lib64/libsqlite3.so.0",
      "/usr/lib/libsqlite3.so",
    }
    for _, candidate in ipairs(linux_paths) do
      if vim.uv.fs_stat(candidate) ~= nil then
        return candidate
      end
    end
  elseif uname.sysname == "Darwin" then
    local homebrew_prefix = vim.uv.os_getenv "HOMEBREW_PREFIX" or "/opt/homebrew"
    return uname.machine == "arm64" and (homebrew_prefix .. "/opt/sqlite/lib/libsqlite3.dylib")
      or "/usr/local/opt/sqlite/lib/libsqlite3.dylib"
  end

  return nil
end

--- Check whether `libsqlite3` can be loaded for the current Neovim binary
--- architecture (mirrors `sqlite.lua`'s resolution order without loading the
--- plugin eagerly).
---@return boolean
M.sqlite_support = function()
  if package.loaded["sqlite.defs"] ~= nil then
    return true
  end

  local clib_path = resolve_sqlite_clib_path()
  local cache_key = clib_path or "libsqlite3"
  if sqlite_support_cache[cache_key] ~= nil then
    return sqlite_support_cache[cache_key]
  end

  local ok_ffi, ffi = pcall(require, "ffi")
  if not ok_ffi then
    sqlite_support_cache[cache_key] = false
    return false
  end

  local ok_load = pcall(ffi.load, cache_key)
  sqlite_support_cache[cache_key] = ok_load
  return ok_load
end

return M
