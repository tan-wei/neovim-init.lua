---@type table<string, any>
local M = {}

local guard_root_names = {
  include = true,
  src = true,
}

local c_source_extensions = {
  c = true,
}

local cpp_header_candidates = {
  "hpp",
  "h",
  "hh",
  "hxx",
}

local c_header_candidates = {
  "h",
}

local function sanitize_guard_part(value)
  local guard = value:gsub("[^%w]", "_"):gsub("_+", "_"):gsub("^_+", ""):gsub("_+$", "")

  if guard == "" then
    return "UNTITLED"
  end

  if guard:match "^[0-9]" then
    guard = "PROJECT_" .. guard
  end

  return guard:upper()
end

local function normalize_path(path)
  return vim.fs.normalize(path):gsub("/+$", "")
end

local function get_header_guard_prefix()
  local configured_prefix = require("util.project_config").get "templates_guard_prefix"
  if type(configured_prefix) == "string" and configured_prefix ~= "" then
    return sanitize_guard_part(configured_prefix)
  end

  local cwd_name = vim.fs.basename(vim.fn.getcwd())
  if cwd_name and cwd_name ~= "" then
    return sanitize_guard_part(cwd_name)
  end

  return "PROJECT"
end

local function get_relative_path(base_dir, file_path)
  if type(vim.fs.relpath) == "function" then
    local relative_path = vim.fs.relpath(base_dir, file_path)
    if relative_path and relative_path ~= "" then
      return relative_path
    end
  end

  local prefix = normalize_path(base_dir) .. "/"

  if file_path:sub(1, #prefix) == prefix then
    return file_path:sub(#prefix + 1)
  end

  return vim.fs.basename(file_path)
end

local function find_guard_base_dir(file_path)
  local cwd = normalize_path(vim.fn.getcwd())
  local current = normalize_path(vim.fs.dirname(file_path))

  while current and current ~= "" do
    if guard_root_names[vim.fs.basename(current)] then
      return current
    end

    if current == cwd then
      return current
    end

    local parent = vim.fs.dirname(current)
    if not parent or parent == current then
      break
    end

    current = normalize_path(parent)
  end

  return cwd
end

---Build a C/C++ include guard macro from project_config prefix and relative path.
---@param bufnr? integer
---@return string
function M.build_header_guard(bufnr)
  local file_path = vim.api.nvim_buf_get_name(bufnr or 0)
  if file_path == "" then
    return "UNTITLED_HEADER_GUARD"
  end

  local base_dir = find_guard_base_dir(file_path)
  local relative_path = get_relative_path(base_dir, normalize_path(file_path))

  return sanitize_guard_part(get_header_guard_prefix() .. "_" .. relative_path)
end

---Detect the matching header for a C/C++ source buffer.
---Checks the same directory first, then a sibling `include/` tree when under `src/`.
---@param bufnr? integer
---@return string
function M.resolve_matching_header(bufnr)
  local file_path = vim.api.nvim_buf_get_name(bufnr or 0)
  local ext = vim.fn.fnamemodify(file_path, ":e"):lower()
  local is_c = c_source_extensions[ext] == true
  local default_ext = is_c and "h" or "hpp"
  local candidates = is_c and c_header_candidates or cpp_header_candidates

  if file_path == "" then
    return "header." .. default_ext
  end

  local normalized = normalize_path(file_path)
  local dir = vim.fs.dirname(normalized)
  local stem = vim.fn.fnamemodify(normalized, ":t:r")
  if stem == "" then
    return "header." .. default_ext
  end

  for _, header_ext in ipairs(candidates) do
    local candidate = dir .. "/" .. stem .. "." .. header_ext
    if vim.uv.fs_stat(candidate) ~= nil then
      return stem .. "." .. header_ext
    end
  end

  local base_dir = find_guard_base_dir(normalized)
  if vim.fs.basename(base_dir) == "src" then
    local include_root = vim.fs.dirname(base_dir) .. "/include"
    if vim.uv.fs_stat(include_root) ~= nil then
      local rel_dir = vim.fs.dirname(get_relative_path(base_dir, normalized))
      local rel_prefix = (rel_dir ~= "." and rel_dir ~= "") and (rel_dir .. "/") or ""

      for _, header_ext in ipairs(candidates) do
        local rel_header = rel_prefix .. stem .. "." .. header_ext
        if vim.uv.fs_stat(include_root .. "/" .. rel_header) ~= nil then
          return rel_header
        end
      end

      if rel_prefix ~= "" then
        for _, header_ext in ipairs(candidates) do
          local flat_header = stem .. "." .. header_ext
          if vim.uv.fs_stat(include_root .. "/" .. flat_header) ~= nil then
            return flat_header
          end
        end
      end
    end
  end

  return stem .. "." .. default_ext
end

return M
