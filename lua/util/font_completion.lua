local os_util = require "util.os"

---@class UserFontCompletionUtil
---@field is_path_enabled fun(path: string, config_root?: string): boolean
---@field is_enabled fun(bufnr?: integer): boolean

---@type UserFontCompletionUtil
local M = {}

-- Exact config-relative paths (under stdpath("config")) where local system
-- font names are configured. Add new standalone files here.
local exact_relative_paths = {
  ["ginit.vim"] = true,
  ["lua/user/neovide.lua"] = true,
  ["lua/user/goneovim.lua"] = true,
  ["lua/user/snippets/typst.lua"] = true,
}

-- Config-relative directory prefixes whose files configure terminal, GUI, or
-- PDF fonts. New platform configs or templates added under these directories
-- automatically enable font completion without changing this file.
local relative_dir_prefixes = {
  "external/config/",
  "templates/md-pdf/",
}

---@param path string|nil
---@return string|nil
local function normalize_path(path)
  if type(path) ~= "string" or path == "" then
    return nil
  end

  local resolved = vim.uv.fs_realpath(path)
  if not resolved then
    local parent = vim.fs.dirname(path)
    local parent_real = parent and vim.uv.fs_realpath(parent) or nil
    if parent_real then
      resolved = vim.fs.joinpath(parent_real, vim.fs.basename(path))
    end
  end

  local normalized = vim.fs.normalize(resolved or path)
  if os_util.is_windows() then
    normalized = normalized:lower()
  end

  return normalized
end

---@param path string
---@param config_root? string
---@return boolean
function M.is_path_enabled(path, config_root)
  local buf_path = normalize_path(path)
  local root = normalize_path(config_root or vim.fn.stdpath "config")
  if not buf_path or not root then
    return false
  end

  local rel = vim.fs.relpath(root, buf_path)
  if not rel then
    return false
  end

  if exact_relative_paths[rel] then
    return true
  end

  for _, prefix in ipairs(relative_dir_prefixes) do
    if vim.startswith(rel, prefix) then
      return true
    end
  end

  return false
end

---@param bufnr? integer
---@return boolean
function M.is_enabled(bufnr)
  bufnr = bufnr or 0
  return M.is_path_enabled(vim.api.nvim_buf_get_name(bufnr))
end

return M
