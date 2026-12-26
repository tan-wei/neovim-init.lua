local M = {}

---@return boolean
function M.is_case_insensitive()
  local os_util = require "util.os"
  return os_util.is_macos() or os_util.is_windows()
end

---@param path string|nil
---@return boolean
function M.is_absolute(path)
  if type(path) ~= "string" or path == "" then
    return false
  end
  return path:sub(1, 1) == "/" or path:match "^[A-Za-z]:[\\/]" ~= nil
end

---@param path string|nil
---@return string|nil
function M.normalize(path)
  if type(path) ~= "string" or path == "" then
    return nil
  end

  local normalized = vim.fs.normalize(path)
  if #normalized > 1 and normalized:sub(-1) == "/" then
    normalized = normalized:gsub("/+$", "")
    if normalized == "" then
      normalized = "/"
    end
  end
  return normalized
end

--- Expand `~`, resolve relative paths against `base_dir` (or cwd), follow
--- symlinks via `fs_realpath` (falling back to realpathing the parent dir for
--- not-yet-created files), and normalize separators / trailing slashes.
---@param path string|nil
---@param base_dir? string
---@return string|nil
function M.resolve(path, base_dir)
  if type(path) ~= "string" or path == "" then
    return nil
  end

  local expanded = vim.fn.expand(path)
  if not M.is_absolute(expanded) then
    expanded = vim.fs.joinpath(base_dir or vim.uv.cwd() or vim.fn.getcwd(), expanded)
  end

  local resolved = vim.uv.fs_realpath(expanded)
  if not resolved then
    local parent = vim.fs.dirname(expanded)
    local parent_real = parent and vim.uv.fs_realpath(parent) or nil
    if parent_real then
      resolved = vim.fs.joinpath(parent_real, vim.fs.basename(expanded))
    end
  end

  return M.normalize(resolved or expanded)
end

---@param path string
---@return string
function M.compare_key(path)
  return M.is_case_insensitive() and path:lower() or path
end

---@param a string|nil
---@param b string|nil
---@return boolean
function M.equals(a, b)
  local norm_a = M.normalize(a)
  local norm_b = M.normalize(b)
  if not norm_a or not norm_b then
    return false
  end
  return M.compare_key(norm_a) == M.compare_key(norm_b)
end

---@param path string|nil
---@param parent string|nil
---@return boolean
function M.is_within(path, parent)
  local norm_path = M.normalize(path)
  local norm_parent = M.normalize(parent)
  if not norm_path or not norm_parent then
    return false
  end

  local p = M.compare_key(norm_path)
  local d = M.compare_key(norm_parent)
  if p == d then
    return true
  end
  if d == "/" then
    return p:sub(1, 1) == "/"
  end
  return p:sub(1, #d + 1) == d .. "/"
end

return M
