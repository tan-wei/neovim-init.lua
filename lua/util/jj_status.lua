local M = {}

local states = {}
local initialized = false
local COOLDOWN_MS = 1000

local status_priority = {
  conflict = 5,
  modified = 4,
  added = 3,
  renamed = 2,
  deleted = 1,
}

local template = [[json({
  "change_id" => stringify(change_id.shortest(8)),
  "bookmarks" => stringify(local_bookmarks.map(|bookmark| stringify(bookmark.name())).join(" ")),
  "description" => description.first_line(),
  "conflict" => conflict,
  "empty" => empty,
  "divergent" => divergent,
  "files" => stringify(self.diff().files().map(|entry| entry.status() ++ "\t" ++ if(entry.target().conflict(), "1", "0") ++ "\t" ++ entry.path().display()).join("\n"))
})]]

local ancestor_bookmark_template =
  [[if(local_bookmarks, local_bookmarks.map(|b| b.name()).join(" "), bookmarks.map(|b| b.name()).join(" "))]]

---@param raw string|nil
---@return string
local function dedupe_bookmarks(raw)
  if type(raw) ~= "string" or raw == "" then
    return ""
  end

  local seen = {}
  local names = {}
  for token in raw:gmatch "%S+" do
    local clean = token:gsub("@.*$", "")
    if clean ~= "" and not seen[clean] then
      seen[clean] = true
      table.insert(names, clean)
    end
  end
  return table.concat(names, " ")
end

---@param status string
---@param is_conflict boolean
---@return string
local function normalize_file_status(status, is_conflict)
  if is_conflict then
    return "conflict"
  end
  if status == "added" then
    return "added"
  end
  if status == "removed" then
    return "deleted"
  end
  if status == "renamed" or status == "copied" then
    return "renamed"
  end
  return "modified"
end

---@param root string
---@param file_status table<string, string>
---@return table<string, string>
local function build_dir_status(root, file_status)
  local norm_root = vim.fs.normalize(root)
  local dir_status = {}

  for abs_path, status in pairs(file_status) do
    local prio = status_priority[status] or 0
    local dir = vim.fs.dirname(abs_path)
    while dir and dir ~= "" do
      local norm_dir = vim.fs.normalize(dir)
      if norm_dir == norm_root or vim.fs.relpath(norm_root, norm_dir) == nil then
        break
      end
      local existing = dir_status[norm_dir]
      if not existing or prio > (status_priority[existing] or 0) then
        dir_status[norm_dir] = status
      end
      local parent = vim.fs.dirname(norm_dir)
      if not parent or parent == norm_dir then
        break
      end
      dir = parent
    end
  end

  return dir_status
end

---@param file_status table<string, string>
---@return table<string, integer>
local function compute_counts(file_status)
  local counts = {
    added = 0,
    modified = 0,
    deleted = 0,
    renamed = 0,
    conflicted = 0,
  }

  for _, status in pairs(file_status) do
    if status == "conflict" then
      counts.conflicted = counts.conflicted + 1
    elseif counts[status] ~= nil then
      counts[status] = counts[status] + 1
    end
  end

  return counts
end

---@param root string
---@param files_raw string|nil
---@return table<string, string>
local function parse_diff_files(root, files_raw)
  local file_status = {}
  if type(files_raw) ~= "string" or files_raw == "" then
    return file_status
  end

  for line in files_raw:gmatch "[^\r\n]+" do
    local raw_status, conflict_flag, rel_path = line:match "^([^\t]+)\t([01])\t(.+)$"
    if raw_status and rel_path and rel_path ~= "" then
      local abs_path = vim.fs.normalize(vim.fs.joinpath(root, rel_path))
      file_status[abs_path] = normalize_file_status(raw_status, conflict_flag == "1")
    end
  end

  return file_status
end

---@param root string
---@param stdout string|nil
---@param file_status table<string, string>
local function merge_resolve_conflicts(root, stdout, file_status)
  if type(stdout) ~= "string" or stdout == "" then
    return
  end

  for line in stdout:gmatch "[^\r\n]+" do
    local rel_path = line:match "^(.-)%s+%d+%-sided conflict" or line:match "^(.-)%s%s+"
    if rel_path and rel_path ~= "" then
      local abs_path = vim.fs.normalize(vim.fs.joinpath(root, vim.trim(rel_path)))
      file_status[abs_path] = "conflict"
    end
  end
end

---@param root string
local function emit_updated(root)
  vim.cmd.redrawstatus()
  vim.api.nvim_exec_autocmds("User", {
    pattern = "JjStatusUpdated",
    modeline = false,
    data = { root = root },
  })
end

---@param path? string
---@return string|nil
function M.find_root(path)
  local directory
  if type(path) == "string" and path ~= "" and not path:match "^%w+://" then
    local stat = vim.uv.fs_stat(path)
    directory = (stat and stat.type == "directory") and path or vim.fs.dirname(path)
  else
    local name = vim.api.nvim_buf_get_name(0)
    directory = vim.bo.buftype == "" and name ~= "" and not name:match "^%w+://" and vim.fs.dirname(name)
      or vim.fn.getcwd()
  end

  local root = vim.fs.root(directory, function(marker)
    return marker == ".jj" or marker == ".git"
  end)
  if root and not vim.uv.fs_stat(vim.fs.joinpath(root, ".jj")) then
    return nil
  end
  return root and vim.fs.normalize(root) or nil
end

function M.get()
  local state = states[vim.b.jj_status_root]
  return state and state.data or nil
end

---@param root string|nil
function M.get_for_root(root)
  if not root then
    return nil
  end
  local state = states[vim.fs.normalize(root)]
  return state and state.data or nil
end

---@param path string|nil
function M.get_for_path(path)
  if type(path) ~= "string" or path == "" then
    return nil
  end
  local norm_path = vim.fs.normalize(path)
  local best_root = nil
  for root in pairs(states) do
    if norm_path == root or vim.fs.relpath(root, norm_path) ~= nil then
      if not best_root or #root > #best_root then
        best_root = root
      end
    end
  end
  return best_root and states[best_root].data or nil
end

---@param root string
local function schedule_trailing_refresh(root, delay_ms)
  local state = states[root]
  if not state then
    return
  end
  if state.timer then
    return
  end
  local timer = vim.uv.new_timer()
  if not timer then
    return
  end
  state.timer = timer
  timer:start(math.max(delay_ms, 50), 0, function()
    timer:stop()
    timer:close()
    state.timer = nil
    vim.schedule(function()
      if state.queued then
        state.queued = false
        M.refresh(root)
      end
    end)
  end)
end

---@param target_path? string
function M.refresh(target_path)
  local root = M.find_root(target_path)
  if target_path == nil then
    vim.b.jj_status_root = root
  end
  if not root or not require("util.provider").executable_exist "jj" then
    return
  end

  local state = states[root] or { data = { root = root }, updated = 0 }
  states[root] = state
  local now = vim.uv.now()
  if state.pending then
    state.queued = true
    return
  end
  local elapsed = now - state.updated
  if elapsed < COOLDOWN_MS then
    state.queued = true
    schedule_trailing_refresh(root, COOLDOWN_MS - elapsed)
    return
  end

  state.pending = true
  state.queued = false
  state.updated = now

  local function finish_refresh(data)
    state.pending = false
    state.data = data
    emit_updated(root)
    if state.queued then
      local remaining = COOLDOWN_MS - (vim.uv.now() - state.updated)
      schedule_trailing_refresh(root, remaining)
    end
  end

  vim.system({ "jj", "--no-pager", "--color=never", "log", "--no-graph", "-r", "@", "-T", template }, {
    cwd = root,
    text = true,
    timeout = 3000,
  }, function(result)
    vim.schedule(function()
      local ok, data = pcall(vim.json.decode, result.stdout or "")
      if result.code ~= 0 or not ok or type(data) ~= "table" or type(data.change_id) ~= "string" then
        finish_refresh { root = root, error = true }
        return
      end

      local file_status = parse_diff_files(root, data.files)
      data.files = nil
      data.root = root
      data.file_status = file_status
      data.dir_status = build_dir_status(root, file_status)
      data.counts = compute_counts(file_status)
      data.ancestor_bookmarks = ""

      local pending_extra = 0
      local function step_done()
        pending_extra = pending_extra - 1
        if pending_extra <= 0 then
          finish_refresh(data)
        end
      end

      -- Merge/inherited conflicts may not appear in `self.diff().files()`, so
      -- query `jj resolve --list` only when `@` actually has conflicts.
      if data.conflict then
        pending_extra = pending_extra + 1
        vim.system({ "jj", "--no-pager", "--color=never", "--ignore-working-copy", "resolve", "--list" }, {
          cwd = root,
          text = true,
          timeout = 3000,
        }, function(resolve_res)
          vim.schedule(function()
            if resolve_res.code == 0 then
              merge_resolve_conflicts(root, resolve_res.stdout, file_status)
              data.dir_status = build_dir_status(root, file_status)
              data.counts = compute_counts(file_status)
            end
            step_done()
          end)
        end)
      end

      -- When `@` carries no direct bookmark (e.g. after `jj new`), look up the
      -- closest ancestor bookmark so lualine still shows the active line of work.
      if not data.bookmarks or data.bookmarks == "" then
        pending_extra = pending_extra + 1
        vim.system({
          "jj",
          "--no-pager",
          "--color=never",
          "--ignore-working-copy",
          "log",
          "--no-graph",
          "-r",
          "latest(::@- & bookmarks())",
          "-T",
          ancestor_bookmark_template,
        }, {
          cwd = root,
          text = true,
          timeout = 3000,
        }, function(bm_res)
          vim.schedule(function()
            if bm_res.code == 0 then
              data.ancestor_bookmarks = dedupe_bookmarks(bm_res.stdout)
            end
            step_done()
          end)
        end)
      end

      if pending_extra == 0 then
        finish_refresh(data)
      end
    end)
  end)
end

---@param bufnr integer
---@return string
local function buffer_text(bufnr)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  if #lines == 0 or (#lines == 1 and lines[1] == "") then
    return ""
  end
  return table.concat(lines, "\n") .. "\n"
end

---@param text string|nil
---@return string
local function normalize_diff_text(text)
  if type(text) ~= "string" or text == "" then
    return ""
  end
  local norm = text:gsub("\r\n", "\n")
  if norm:sub(-1) ~= "\n" then
    norm = norm .. "\n"
  end
  return norm
end

---@param base_text string
---@param cur_text string
---@return { start: integer, finish: integer }[]
local function hunks_from_vim_diff(base_text, cur_text)
  if base_text == cur_text then
    return {}
  end
  local diff_fn = (vim.text and vim.text.diff) or vim.diff
  local indices = diff_fn(base_text, cur_text, { result_type = "indices" })
  if type(indices) ~= "table" then
    return {}
  end

  local hunks = {}
  for _, entry in ipairs(indices) do
    local start_b, count_b = entry[3], entry[4]
    if count_b > 0 then
      table.insert(hunks, { start = start_b, finish = start_b + count_b - 1 })
    else
      local line = math.max(1, start_b)
      table.insert(hunks, { start = line, finish = line })
    end
  end
  return hunks
end

---@param stdout string|nil
---@return { start: integer, finish: integer }[]
local function hunks_from_git_diff(stdout)
  local hunks = {}
  if type(stdout) ~= "string" or stdout == "" then
    return hunks
  end

  for line in stdout:gmatch "[^\r\n]+" do
    local new_start, new_count = line:match "^@@ %-%d+,?%d* %+(%d+),?(%d*) @@"
    if new_start then
      local start_line = tonumber(new_start) or 1
      local count = new_count ~= "" and tonumber(new_count) or 1
      if count > 0 then
        table.insert(hunks, { start = start_line, finish = start_line + count - 1 })
      else
        local anchor = math.max(1, start_line)
        table.insert(hunks, { start = anchor, finish = anchor })
      end
    end
  end
  return hunks
end

---@param root string
---@param rel_path string
---@param bufnr integer
---@return { start: integer, finish: integer }[]|nil, string|nil
local function get_buffer_hunks(root, rel_path, bufnr)
  local cur_text = buffer_text(bufnr)
  local show_res = vim
    .system({ "jj", "--no-pager", "--color=never", "--ignore-working-copy", "file", "show", "-r", "@-", "--", rel_path }, {
      cwd = root,
      text = true,
      timeout = 3000,
    })
    :wait()

  if show_res.code == 0 then
    return hunks_from_vim_diff(normalize_diff_text(show_res.stdout), cur_text), nil
  end

  local stderr = show_res.stderr or ""
  if stderr:find("No such path", 1, true) or stderr:find("does not exist", 1, true) then
    return hunks_from_vim_diff("", cur_text), nil
  end

  if stderr:find("more than one revision", 1, true) then
    local diff_res = vim
      .system({ "jj", "--no-pager", "--color=never", "diff", "--git", "--context=0", "-r", "@", "--", rel_path }, {
        cwd = root,
        text = true,
        timeout = 3000,
      })
      :wait()
    if diff_res.code == 0 then
      return hunks_from_git_diff(diff_res.stdout), nil
    end
    return nil, vim.trim(diff_res.stderr or "jj diff failed")
  end

  return nil, vim.trim(stderr ~= "" and stderr or "jj file show failed")
end

---@param direction "next"|"prev"
---@param opts? { count?: integer, wrap?: boolean, bufnr?: integer }
---@return boolean
function M.nav_hunk(direction, opts)
  opts = opts or {}
  local bufnr = opts.bufnr or vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].buftype ~= "" then
    return false
  end

  local filepath = vim.api.nvim_buf_get_name(bufnr)
  if filepath == "" or filepath:match "^%w+://" then
    return false
  end

  if not require("util.provider").executable_exist "jj" then
    vim.notify("jj executable not found", vim.log.levels.WARN)
    return false
  end

  local root = M.find_root(filepath)
  if not root then
    vim.notify("Not in a Jujutsu repository", vim.log.levels.INFO)
    return false
  end

  local rel_path = vim.fs.relpath(root, vim.fs.normalize(filepath))
  if not rel_path or rel_path == "" then
    return false
  end

  local hunks, err = get_buffer_hunks(root, rel_path, bufnr)
  if err then
    vim.notify("JJ hunk jump failed: " .. err, vim.log.levels.WARN)
    return false
  end
  if not hunks or #hunks == 0 then
    return false
  end

  local win = vim.api.nvim_get_current_win()
  local row = vim.api.nvim_win_get_cursor(win)[1]
  local wrap = opts.wrap
  if wrap == nil then
    wrap = vim.o.wrapscan
  end
  local count = math.max(1, tonumber(opts.count) or 1)
  local target_idx

  if direction == "next" then
    for i, hunk in ipairs(hunks) do
      if hunk.start > row then
        target_idx = i
        break
      end
    end
    if not target_idx then
      if not wrap then
        return false
      end
      target_idx = 1
    end
    if count > 1 then
      if wrap then
        target_idx = ((target_idx - 1 + (count - 1)) % #hunks) + 1
      else
        target_idx = math.min(#hunks, target_idx + count - 1)
      end
    end
  else
    for i = #hunks, 1, -1 do
      if hunks[i].start < row then
        target_idx = i
        break
      end
    end
    if not target_idx then
      if not wrap then
        return false
      end
      target_idx = #hunks
    end
    if count > 1 then
      if wrap then
        target_idx = ((target_idx - 1 - (count - 1)) % #hunks) + 1
      else
        target_idx = math.max(1, target_idx - (count - 1))
      end
    end
  end

  local line_count = math.max(1, vim.api.nvim_buf_line_count(bufnr))
  local target_line = math.min(line_count, math.max(1, hunks[target_idx].start))
  if target_line == row then
    return false
  end

  vim.cmd "normal! m'"
  vim.api.nvim_win_set_cursor(win, { target_line, 0 })
  pcall(vim.cmd, "normal! zv")
  return true
end

function M.setup()
  if initialized then
    return
  end
  initialized = true
  local group = vim.api.nvim_create_augroup("JujutsuStatus", { clear = true })
  vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained", "TermLeave", "DirChanged" }, {
    group = group,
    callback = function()
      M.refresh()
    end,
  })
  M.refresh()
end

return M
