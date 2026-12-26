local path_util = require "util.path"

local M = {}

local function get_git_branch(dir)
  if not require("util.provider").executable_exist "git" then
    return nil
  end

  local res = vim.system({ "git", "-C", dir, "rev-parse", "--abbrev-ref", "HEAD" }, { text = true }):wait()
  if res.code ~= 0 then
    return nil
  end

  local branch = vim.trim(res.stdout or "")
  if branch == "" or branch == "HEAD" then
    return nil
  end
  return branch
end

---@class SessionOpenMatch
---@field dir string
---@field path string
---@field session_name string

---@param target_path string
---@param opts? { exact_dir?: boolean }
---@return SessionOpenMatch?
function M.find_session_for_path(target_path, opts)
  local normalized_target = path_util.resolve(target_path)
  if not normalized_target then
    return nil
  end

  local ok_lib, lib = pcall(require, "auto-session.lib")
  if not ok_lib or type(lib.get_session_list) ~= "function" then
    return nil
  end

  local ok_cfg, cfg = pcall(require, "auto-session.config")
  local root_dir = (ok_cfg and cfg.root_dir) or (vim.fn.stdpath "data" .. "/sessions/")
  root_dir = lib.validate_root_dir(root_dir)

  local raw = lib.get_session_list(root_dir) or {}
  local exact_dir = opts and opts.exact_dir == true
  local best_len = -1
  local candidates = {}

  for _, entry in ipairs(raw) do
    local dir_raw = entry.display_name_component
    if type(dir_raw) == "string" and dir_raw ~= "" then
      local dir = path_util.resolve(dir_raw)
      if dir and vim.fn.isdirectory(dir) == 1 then
        local matched = exact_dir and path_util.equals(normalized_target, dir)
          or (not exact_dir and path_util.is_within(normalized_target, dir))
        if matched then
          local dir_len = #dir
          if dir_len > best_len then
            best_len = dir_len
            candidates = { { dir = dir, path = entry.path, session_name = entry.session_name } }
          elseif dir_len == best_len then
            table.insert(candidates, { dir = dir, path = entry.path, session_name = entry.session_name })
          end
        end
      end
    end
  end

  if #candidates == 0 then
    return nil
  end

  if #candidates == 1 then
    return candidates[1]
  end

  -- Multiple saved sessions for the same directory (e.g. git_use_branch_name):
  -- prefer the session matching the directory's current Git branch, otherwise
  -- fall back to the most recently modified entry (candidates[1]).
  local branch = get_git_branch(candidates[1].dir)
  if branch then
    local suffix = "|" .. branch
    local legacy_suffix = "_" .. branch
    for _, cand in ipairs(candidates) do
      if vim.endswith(cand.session_name, suffix) or vim.endswith(cand.session_name, legacy_suffix) then
        return cand
      end
    end
  end

  return candidates[1]
end

---@param session SessionOpenMatch
---@return boolean
local function is_current_session(session)
  local current = vim.v.this_session
  if type(current) ~= "string" or current == "" then
    return false
  end

  local norm_cur = path_util.resolve(current)
  local norm_target = path_util.resolve(session.path)
  return path_util.equals(norm_cur, norm_target)
end

---@param session SessionOpenMatch
---@return boolean
function M.restore_session(session)
  if is_current_session(session) then
    return true
  end

  local ok_as, auto_session = pcall(require, "auto-session")
  if not ok_as then
    return false
  end

  if type(vim.v.this_session) == "string" and vim.v.this_session ~= "" then
    pcall(auto_session.auto_save_session)
  end

  return auto_session.restore_session_file(session.path) == true
end

local function focus_normal_window()
  local cur_win = vim.api.nvim_get_current_win()
  local cur_buf = vim.api.nvim_win_get_buf(cur_win)
  local cur_ft = vim.bo[cur_buf].filetype
  if vim.bo[cur_buf].buftype == "" and cur_ft ~= "NvimTree" and cur_ft ~= "Outline" then
    return
  end

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_config(win).relative == "" then
      local buf = vim.api.nvim_win_get_buf(win)
      local ft = vim.bo[buf].filetype
      if vim.bo[buf].buftype == "" and ft ~= "NvimTree" and ft ~= "Outline" then
        vim.api.nvim_set_current_win(win)
        return
      end
    end
  end
end

---@param files (string|{ path: string, line?: integer, col?: integer })[]
function M.open_files(files)
  if type(files) ~= "table" or #files == 0 then
    return
  end

  local resolved = {}
  for _, item in ipairs(files) do
    if type(item) == "string" then
      local path = path_util.resolve(item)
      if path then
        table.insert(resolved, { path = path })
      end
    elseif type(item) == "table" and type(item.path) == "string" then
      local path = path_util.resolve(item.path)
      if path then
        table.insert(resolved, { path = path, line = item.line, col = item.col })
      end
    end
  end

  if #resolved == 0 then
    return
  end

  local primary = resolved[1]
  local session = M.find_session_for_path(primary.path)
  local restored = false
  if session then
    restored = M.restore_session(session)
  end

  if restored then
    focus_normal_window()
    vim.cmd("drop " .. vim.fn.fnameescape(primary.path))
  else
    vim.cmd("edit " .. vim.fn.fnameescape(primary.path))
  end

  if primary.line and primary.line > 0 then
    local col = (primary.col and primary.col > 0) and (primary.col - 1) or 0
    pcall(vim.api.nvim_win_set_cursor, 0, { primary.line, col })
  end

  for i = 2, #resolved do
    vim.cmd("badd " .. vim.fn.fnameescape(resolved[i].path))
  end
end

---@param dir string
---@param fallback? fun()
function M.open_dir(dir, fallback)
  local normalized = path_util.resolve(dir)
  if not normalized then
    return
  end

  local session = M.find_session_for_path(normalized, { exact_dir = true })
  if session and M.restore_session(session) then
    return
  end

  vim.cmd("cd " .. vim.fn.fnameescape(normalized))
  if type(fallback) == "function" then
    fallback()
  end
end

--- fzf-lua `actions.default` handler that restores a file's saved auto-session
--- (if any) before focusing/opening the selected file(s).
---@param selected string[]
---@param opts? table
function M.fzf_default_action(selected, opts)
  if type(selected) ~= "table" or #selected == 0 then
    return
  end

  local fzf_path = require "fzf-lua.path"
  local base_dir = opts and opts.cwd or nil
  local entries = {}

  for _, sel in ipairs(selected) do
    local entry = fzf_path.entry_to_file(sel, opts)
    local path = entry and entry.path
    if type(path) == "string" and path ~= "" then
      local normalized = path_util.resolve(path, base_dir)
      if normalized then
        table.insert(entries, {
          path = normalized,
          line = entry.line,
          col = entry.col,
        })
      end
    end
  end

  M.open_files(entries)
end

return M
