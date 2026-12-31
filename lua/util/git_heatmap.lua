local highlight = require "util.highlight"
local path_util = require "util.path"

local M = {}

local WEEKS = 24
local SPARKLINE_DAYS = 14
local CACHE_TTL_SECS = 300
local CELL_CHAR = "■ "
local EMPTY_CELL = "  "
local SESSION_NAME_WIDTH = 18
local DAY_LABELS = {
  [1] = "    ", -- Sun
  [2] = "Mon ",
  [3] = "    ", -- Tue
  [4] = "Wed ",
  [5] = "    ", -- Thu
  [6] = "Fri ",
  [7] = "    ", -- Sat
}
local MONTH_NAMES = {
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "May",
  "Jun",
  "Jul",
  "Aug",
  "Sep",
  "Oct",
  "Nov",
  "Dec",
}

local RAW_X11_GREEN = 0x90ee90

---@class GitHeatmapSession
---@field name string
---@field dir string
---@field path string
---@field session_name string
---@field repo_root? string

---@type table<string, { counts: table<string, integer>, author?: string, no_user?: boolean, fetched_at: integer, mtime: integer, loading?: boolean }>
local cache = {}
---@type table<string, { commits: { hash: string, rel_time: string, subject: string }[], limit: integer, fetched_at: integer, mtime: integer, loading?: boolean }>
local commits_cache = {}
---@type table<string, { branch: string, ahead_behind?: string, entries: { xy: string, file: string }[], total: integer, fetched_at: integer, loading?: boolean }>
local status_cache = {}
local STATUS_TTL_SECS = 30
local hl_autocmd_registered = false
local selected_repo_root = nil
local last_cwd = nil
local session_offset = 0
local session_page_size = 5

---@param text string
---@param width integer
---@return string
local function pad_right(text, width)
  local len = vim.fn.strdisplaywidth(text)
  if len > width then
    local trimmed = vim.fn.strcharpart(text, 0, math.max(1, width - 1)) .. "…"
    len = vim.fn.strdisplaywidth(trimmed)
    return trimmed .. (" "):rep(math.max(0, width - len))
  end
  return text .. (" "):rep(width - len)
end

---@param dir? string
---@return string?
function M.get_repo_root(dir)
  if not require("util.provider").executable_exist "git" then
    return nil
  end

  local target = dir or vim.fn.getcwd()
  if not target or target == "" then
    return nil
  end

  if Snacks and Snacks.git and type(Snacks.git.get_root) == "function" then
    return Snacks.git.get_root(target)
  end

  return vim.fs.root(target, ".git")
end

local function resolve_git_dir(root)
  local dot_git = vim.fs.joinpath(root, ".git")
  local stat = vim.uv.fs_stat(dot_git)
  if not stat then
    return nil
  end
  if stat.type == "directory" then
    return dot_git
  end
  if stat.type == "file" then
    local ok, lines = pcall(vim.fn.readfile, dot_git, "", 1)
    if ok and type(lines) == "table" and type(lines[1]) == "string" then
      local gitdir = lines[1]:match "^gitdir:%s*(.+)%s*$"
      if gitdir and gitdir ~= "" then
        return path_util.resolve(gitdir, root)
      end
    end
  end
  return nil
end

local function head_log_mtime(root)
  local git_dir = resolve_git_dir(root)
  if not git_dir then
    return 0
  end

  local candidates = {
    vim.fs.joinpath(git_dir, "logs", "HEAD"),
    vim.fs.joinpath(git_dir, "HEAD"),
  }
  for _, path in ipairs(candidates) do
    local stat = vim.uv.fs_stat(path)
    if stat and stat.mtime and stat.mtime.sec then
      return stat.mtime.sec
    end
  end
  return 0
end

local function resolve_theme_green(normal_bg)
  local candidates = {
    "RainbowDelimiterGreen",
    "@string",
    "String",
    "DiagnosticOk",
    "DiffAdd",
  }

  for _, group in ipairs(candidates) do
    local fg = highlight.first({ group }, "fg", nil)
    if fg and fg ~= normal_bg and fg ~= RAW_X11_GREEN then
      return fg
    end
  end

  local term_green = highlight.parse_color(vim.g.terminal_color_2)
  if term_green and term_green ~= normal_bg then
    return term_green
  end

  return 0x98c379
end

function M.apply_highlights()
  local normal = highlight.get "Normal" or {}
  local normal_fg = normal.fg
  local normal_bg = normal.bg
  local green = resolve_theme_green(normal_bg)

  if normal_bg then
    local empty_fg = normal_fg and highlight.blend(normal_fg, normal_bg, 0.14)
      or highlight.first({ "Comment", "NonText" }, "fg", 0x3b4261)
    vim.api.nvim_set_hl(0, "SnacksGitHeat0", { fg = empty_fg })
    vim.api.nvim_set_hl(0, "SnacksGitHeat1", { fg = highlight.blend(green, normal_bg, 0.34) })
    vim.api.nvim_set_hl(0, "SnacksGitHeat2", { fg = highlight.blend(green, normal_bg, 0.56) })
    vim.api.nvim_set_hl(0, "SnacksGitHeat3", { fg = highlight.blend(green, normal_bg, 0.78) })
    vim.api.nvim_set_hl(0, "SnacksGitHeat4", { fg = green })
    return
  end

  -- Transparent background fallback: link to existing theme highlight groups.
  vim.api.nvim_set_hl(0, "SnacksGitHeat0", { link = "NonText" })
  vim.api.nvim_set_hl(0, "SnacksGitHeat1", { link = "Comment" })
  vim.api.nvim_set_hl(0, "SnacksGitHeat2", { fg = green })
  vim.api.nvim_set_hl(0, "SnacksGitHeat3", { fg = green })
  vim.api.nvim_set_hl(0, "SnacksGitHeat4", { fg = green, bold = true })
end

function M.setup_highlights()
  M.apply_highlights()

  if hl_autocmd_registered then
    return
  end
  hl_autocmd_registered = true

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserSnacksGitHeatmapHighlights", { clear = true }),
    callback = M.apply_highlights,
  })
end

--- Build date metadata for a 24-week Sun..Sat calendar ending on `now_ts`.
---@param now_ts? integer
local function build_calendar(now_ts)
  local now_tbl = os.date("*t", now_ts or os.time())
  -- Anchor at local noon so DST +/- 1h transitions never skip or duplicate a day.
  local today_noon = os.time {
    year = now_tbl.year,
    month = now_tbl.month,
    day = now_tbl.day,
    hour = 12,
    min = 0,
    sec = 0,
  }
  local today_wday = now_tbl.wday -- 1 = Sun .. 7 = Sat
  local day_secs = 86400
  local start_noon = today_noon - ((today_wday - 1) + (WEEKS - 1) * 7) * day_secs

  local cells = {}
  for row = 1, 7 do
    cells[row] = {}
  end

  local month_positions = {}
  local last_month = nil

  for week = 1, WEEKS do
    local week_start = start_noon + (week - 1) * 7 * day_secs
    local week_tbl = os.date("*t", week_start)
    if week_tbl.month ~= last_month then
      table.insert(month_positions, { week = week, label = MONTH_NAMES[week_tbl.month] })
      last_month = week_tbl.month
    end

    for row = 1, 7 do
      local ts = week_start + (row - 1) * day_secs
      cells[row][week] = {
        date = os.date("%Y-%m-%d", ts),
        future = ts > today_noon,
      }
    end
  end

  local total_width = WEEKS * 2
  local chars = {}
  for i = 1, total_width do
    chars[i] = " "
  end

  local min_col = 1
  for _, item in ipairs(month_positions) do
    local col = (item.week - 1) * 2 + 1
    if col >= min_col and col + #item.label - 1 <= total_width then
      for i = 1, #item.label do
        chars[col + i - 1] = item.label:sub(i, i)
      end
      min_col = col + #item.label + 1
    end
  end

  local recent_dates = {}
  for offset = SPARKLINE_DAYS - 1, 0, -1 do
    table.insert(recent_dates, os.date("%Y-%m-%d", today_noon - offset * day_secs))
  end

  return {
    start_ts = start_noon,
    today_ts = today_noon,
    start_date = os.date("%Y-%m-%d", start_noon),
    cells = cells,
    month_row = table.concat(chars),
    recent_dates = recent_dates,
  }
end

---@param count integer
---@param scale_max integer
---@return integer level 0..4
local function heat_level(count, scale_max)
  if count <= 0 then
    return 0
  end
  if scale_max <= 4 then
    return math.min(4, count)
  end
  return math.max(1, math.min(4, math.ceil((count / scale_max) * 4)))
end

local function compute_stats(counts, cal)
  local total = 0
  local non_zero = {}

  for week = 1, WEEKS do
    for row = 1, 7 do
      local cell = cal.cells[row][week]
      if not cell.future then
        local c = counts[cell.date] or 0
        total = total + c
        if c > 0 then
          table.insert(non_zero, c)
        end
      end
    end
  end

  table.sort(non_zero)
  local scale_max = 0
  if #non_zero > 0 then
    -- Use 95th percentile so a single huge bulk-commit day does not wash out the rest.
    local p95_idx = math.max(1, math.min(#non_zero, math.ceil(#non_zero * 0.95)))
    scale_max = non_zero[p95_idx]
  end

  local day_secs = 86400
  local today_key = os.date("%Y-%m-%d", cal.today_ts)
  local cursor_ts = (counts[today_key] or 0) > 0 and cal.today_ts or (cal.today_ts - day_secs)
  local streak = 0
  while cursor_ts >= cal.start_ts do
    local key = os.date("%Y-%m-%d", cursor_ts)
    if (counts[key] or 0) > 0 then
      streak = streak + 1
      cursor_ts = cursor_ts - day_secs
    else
      break
    end
  end

  return total, streak, scale_max
end

---@param root string
---@param start_date string
---@param on_done? fun()
local function fetch_async(root, start_date, on_done)
  local entry = cache[root]
  if entry and entry.loading then
    return
  end

  local mtime = head_log_mtime(root)
  cache[root] = {
    counts = entry and entry.counts or {},
    author = entry and entry.author or nil,
    fetched_at = entry and entry.fetched_at or 0,
    mtime = mtime,
    loading = true,
  }

  local function finish_no_user()
    vim.schedule(function()
      cache[root] = {
        counts = {},
        author = nil,
        no_user = true,
        fetched_at = os.time(),
        mtime = head_log_mtime(root),
        loading = false,
      }
      if on_done then
        on_done()
      elseif Snacks and Snacks.dashboard and type(Snacks.dashboard.update) == "function" then
        pcall(Snacks.dashboard.update)
      end
    end)
  end

  local function run_git_log(author)
    if not author or author == "" then
      finish_no_user()
      return
    end

    local cmd = {
      "git",
      "-C",
      root,
      "log",
      "--all",
      "--since=" .. start_date .. " 00:00:00",
      "--format=%ad",
      "--date=short",
      "--fixed-strings",
      "--author=" .. author,
    }

    vim.system(cmd, { text = true }, function(res)
      local counts = {}
      if res.code == 0 and type(res.stdout) == "string" then
        for line in res.stdout:gmatch "[^\r\n]+" do
          local date = line:match "^(%d%d%d%d%-%d%d%-%d%d)$"
          if date then
            counts[date] = (counts[date] or 0) + 1
          end
        end
      end

      vim.schedule(function()
        cache[root] = {
          counts = counts,
          author = author,
          no_user = false,
          fetched_at = os.time(),
          mtime = head_log_mtime(root),
          loading = false,
        }
        if on_done then
          on_done()
        elseif Snacks and Snacks.dashboard and type(Snacks.dashboard.update) == "function" then
          pcall(Snacks.dashboard.update)
        end
      end)
    end)
  end

  -- Resolve the repository's effective user (repo-local first, then global).
  -- If neither user.email nor user.name is configured, skip unfiltered
  -- `git log --all` so cloned upstream repos are never attributed to the user.
  vim.system({ "git", "-C", root, "config", "user.email" }, { text = true }, function(email_res)
    local email = email_res.code == 0 and vim.trim(email_res.stdout or "") or ""
    if email ~= "" then
      run_git_log(email)
      return
    end

    vim.system({ "git", "-C", root, "config", "user.name" }, { text = true }, function(name_res)
      local name = name_res.code == 0 and vim.trim(name_res.stdout or "") or ""
      run_git_log(name ~= "" and name or nil)
    end)
  end)
end

---@param root string
---@param start_date string
---@param on_done? fun()
---@return table<string, integer>, boolean is_loading, boolean no_user
function M.get_counts(root, start_date, on_done)
  local entry = cache[root]
  local now = os.time()
  local mtime = head_log_mtime(root)

  if not entry or (not entry.loading and (now - entry.fetched_at >= CACHE_TTL_SECS or entry.mtime ~= mtime)) then
    fetch_async(root, start_date, on_done)
    entry = cache[root]
  end

  return (entry and entry.counts or {}),
    (entry and entry.loading == true and entry.fetched_at == 0),
    (entry and entry.no_user == true)
end

local function get_current_branch(dir)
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

local SESSION_LIST_TTL_NS = 5 * 1e9
---@type { sessions: GitHeatmapSession[], fetched_at: integer }?
local session_list_cache = nil
local session_cache_augroup_ready = false

local function invalidate_session_list_cache()
  session_list_cache = nil
end

local function ensure_session_cache_autocmds()
  if session_cache_augroup_ready then
    return
  end
  session_cache_augroup_ready = true
  vim.api.nvim_create_autocmd({ "FocusGained", "SessionLoadPost" }, {
    group = vim.api.nvim_create_augroup("UserGitHeatmapSessionCache", { clear = true }),
    callback = invalidate_session_list_cache,
  })
end

---@param sessions GitHeatmapSession[]
---@param limit? integer
---@return GitHeatmapSession[]
local function slice_sessions(sessions, limit)
  if not limit or #sessions <= limit then
    return sessions
  end
  local out = {}
  for i = 1, limit do
    out[i] = sessions[i]
  end
  return out
end

--- List saved auto-session entries (most recently used directories first),
--- filtering out deleted directories and resolving each session's Git repo root.
--- When a directory has multiple branch-specific sessions, prefer the one
--- matching the repo's currently checked-out branch.
---@param limit? integer
---@return GitHeatmapSession[]
function M.list_sessions(limit)
  ensure_session_cache_autocmds()

  local now = vim.uv.hrtime()
  if session_list_cache and (now - session_list_cache.fetched_at) < SESSION_LIST_TTL_NS then
    return slice_sessions(session_list_cache.sessions, limit)
  end

  local ok_lib, lib = pcall(require, "auto-session.lib")
  if not ok_lib or type(lib.get_session_list) ~= "function" then
    return {}
  end

  local ok_cfg, cfg = pcall(require, "auto-session.config")
  local root_dir = (ok_cfg and cfg.root_dir) or (vim.fn.stdpath "data" .. "/sessions/")
  root_dir = lib.validate_root_dir(root_dir)

  local raw = lib.get_session_list(root_dir) or {}
  local dir_order = {}
  local grouped = {}

  for _, entry in ipairs(raw) do
    local dir = entry.display_name_component
    if type(dir) == "string" and dir ~= "" then
      local expanded = path_util.resolve(dir)
      if expanded and vim.fn.isdirectory(expanded) == 1 then
        local key = path_util.compare_key(expanded)
        if not grouped[key] then
          grouped[key] = { dir = expanded, entries = {} }
          table.insert(dir_order, key)
        end
        table.insert(grouped[key].entries, entry)
      end
    end
  end

  local sessions = {}
  for _, key in ipairs(dir_order) do
    local group = grouped[key]
    local expanded = group.dir
    local chosen = group.entries[1]

    if #group.entries > 1 then
      local branch = get_current_branch(expanded)
      if branch then
        local suffix = "|" .. branch
        local legacy_suffix = "_" .. branch
        for _, cand in ipairs(group.entries) do
          if vim.endswith(cand.session_name, suffix) or vim.endswith(cand.session_name, legacy_suffix) then
            chosen = cand
            break
          end
        end
      end
    end

    local name = vim.fs.basename(expanded)
    if name == "" then
      name = expanded
    end

    table.insert(sessions, {
      name = name,
      dir = expanded,
      path = chosen.path,
      session_name = chosen.session_name,
      repo_root = M.get_repo_root(expanded),
    })
  end

  session_list_cache = {
    sessions = sessions,
    fetched_at = now,
  }

  return slice_sessions(sessions, limit)
end

--- Build the ordered list of Git repo targets available for the 24w heatmap.
--- Current repo (when inside one) is placed first, followed by saved Git sessions.
---@param dir? string
---@return { name: string, root: string }[]
local function build_heatmap_targets(dir)
  local targets = {}
  local seen = {}

  local current_root = M.get_repo_root(dir)
  if current_root then
    local norm = vim.fs.normalize(current_root)
    seen[norm] = true
    table.insert(targets, { name = vim.fs.basename(norm), root = norm })
  end

  for _, session in ipairs(M.list_sessions()) do
    if session.repo_root then
      local norm = vim.fs.normalize(session.repo_root)
      if not seen[norm] then
        seen[norm] = true
        table.insert(targets, { name = session.name, root = norm })
      end
    end
  end

  return targets
end

---@param sessions GitHeatmapSession[]
---@param limit integer
---@return integer
local function clamp_session_offset(sessions, limit)
  local max_offset = math.max(0, #sessions - limit)
  session_offset = math.max(0, math.min(session_offset, max_offset))
  return max_offset
end

--- Scroll `session_offset` minimally so at least one saved session belonging to
--- `repo_root` is inside the fixed-height `[session_offset + 1, session_offset + limit]`
--- viewport. No-op when a matching session is already visible or when `repo_root`
--- does not correspond to any saved session (e.g. an unsaved cwd repo).
---@param sessions GitHeatmapSession[]
---@param repo_root? string
---@param limit? integer
local function ensure_repo_visible(sessions, repo_root, limit)
  local page_size = limit or session_page_size
  clamp_session_offset(sessions, page_size)
  if not repo_root or #sessions <= page_size then
    return
  end

  local first_match = nil
  local first_visible = session_offset + 1
  local last_visible = session_offset + page_size

  for i, session in ipairs(sessions) do
    if session.repo_root and vim.fs.normalize(session.repo_root) == repo_root then
      if i >= first_visible and i <= last_visible then
        return
      end
      first_match = first_match or i
    end
  end

  if not first_match then
    return
  end

  if first_match < first_visible then
    session_offset = first_match - 1
  elseif first_match > last_visible then
    session_offset = first_match - page_size
  end
  clamp_session_offset(sessions, page_size)
end

---@param dir? string
---@return { name: string, root: string }[], integer active_idx
local function resolve_active_target(dir)
  local cwd = vim.fs.normalize(dir or vim.fn.getcwd())
  local targets = build_heatmap_targets(cwd)
  if #targets == 0 then
    selected_repo_root = nil
    return targets, 0
  end

  if last_cwd ~= cwd then
    last_cwd = cwd
    selected_repo_root = targets[1].root
    session_offset = 0
    ensure_repo_visible(M.list_sessions(), selected_repo_root, session_page_size)
  end

  for i, target in ipairs(targets) do
    if target.root == selected_repo_root then
      return targets, i
    end
  end

  selected_repo_root = targets[1].root
  ensure_repo_visible(M.list_sessions(), selected_repo_root, session_page_size)
  return targets, 1
end

---@param delta integer -1 for previous, +1 for next
function M.cycle_session(delta)
  local targets, idx = resolve_active_target()
  if #targets <= 1 then
    return
  end

  local next_idx = ((idx - 1 + delta) % #targets) + 1
  selected_repo_root = targets[next_idx].root
  ensure_repo_visible(M.list_sessions(), selected_repo_root, session_page_size)
  if Snacks and Snacks.dashboard and type(Snacks.dashboard.update) == "function" then
    pcall(Snacks.dashboard.update)
  end
end

--- Scroll the fixed-height `Sessions (14d)` viewport up (`delta < 0`) or down
--- (`delta > 0`) without altering the selected Git heatmap target.
---@param delta integer
function M.scroll_sessions(delta)
  local sessions = M.list_sessions()
  local max_offset = clamp_session_offset(sessions, session_page_size)
  if max_offset == 0 then
    return
  end

  local next_offset = math.max(0, math.min(session_offset + delta, max_offset))
  if next_offset == session_offset then
    return
  end

  session_offset = next_offset
  if Snacks and Snacks.dashboard and type(Snacks.dashboard.update) == "function" then
    pcall(Snacks.dashboard.update)
  end
end

local function format_rel_time(epoch)
  local ts = tonumber(epoch)
  if not ts then
    return ""
  end

  local diff = math.max(0, os.time() - ts)
  if diff < 60 then
    return ("%ds ago"):format(diff)
  elseif diff < 3600 then
    return ("%dm ago"):format(math.floor(diff / 60))
  elseif diff < 86400 then
    return ("%dh ago"):format(math.floor(diff / 3600))
  elseif diff < 86400 * 14 then
    return ("%dd ago"):format(math.floor(diff / 86400))
  elseif diff < 86400 * 60 then
    return ("%dw ago"):format(math.floor(diff / (86400 * 7)))
  elseif diff < 86400 * 365 then
    return ("%dmo ago"):format(math.floor(diff / (86400 * 30)))
  end

  return ("%dy ago"):format(math.floor(diff / (86400 * 365)))
end

local function truncate_text(text, max_width)
  if vim.fn.strdisplaywidth(text) <= max_width then
    return text
  end

  local target = math.max(1, max_width - 1)
  local chars = vim.fn.strchars(text)
  local acc = {}
  local width = 0
  for i = 0, chars - 1 do
    local ch = vim.fn.strcharpart(text, i, 1)
    local w = vim.fn.strdisplaywidth(ch)
    if width + w > target then
      break
    end
    table.insert(acc, ch)
    width = width + w
  end
  return table.concat(acc) .. "…"
end

local function fetch_commits_async(root, limit)
  local existing = commits_cache[root]
  if existing and existing.loading then
    return
  end

  commits_cache[root] = {
    commits = existing and existing.commits or {},
    limit = limit,
    fetched_at = existing and existing.fetched_at or 0,
    mtime = head_log_mtime(root),
    loading = true,
  }

  local args = {
    "git",
    "-C",
    root,
    "log",
    "-n",
    tostring(limit),
    "--format=%h%x1f%ct%x1f%s",
  }

  vim.system(args, { text = true }, function(res)
    local commits = {}
    if res.code == 0 and res.stdout then
      for line in res.stdout:gmatch "[^\r\n]+" do
        local hash, epoch, subject = line:match "^([^\31]+)\31([^\31]+)\31(.*)$"
        if hash and subject then
          table.insert(commits, {
            hash = hash,
            rel_time = format_rel_time(epoch),
            subject = subject,
          })
        end
      end
    end

    vim.schedule(function()
      commits_cache[root] = {
        commits = commits,
        limit = limit,
        fetched_at = os.time(),
        mtime = head_log_mtime(root),
        loading = false,
      }
      if Snacks and Snacks.dashboard and type(Snacks.dashboard.update) == "function" then
        pcall(Snacks.dashboard.update)
      end
    end)
  end)
end

local function get_recent_commits(root, limit)
  local entry = commits_cache[root]
  local now = os.time()
  local mtime = head_log_mtime(root)

  if
    not entry
    or (
      not entry.loading
      and (now - entry.fetched_at >= CACHE_TTL_SECS or entry.mtime ~= mtime or limit > (entry.limit or 0))
    )
  then
    fetch_commits_async(root, limit)
    entry = commits_cache[root]
  end

  local commits = entry and entry.commits or {}
  if #commits > limit then
    commits = vim.list_slice(commits, 1, limit)
  end
  return commits, (entry and entry.loading == true and entry.fetched_at == 0)
end

local function fetch_status_async(root)
  local existing = status_cache[root]
  if existing and existing.loading then
    return
  end

  status_cache[root] = {
    branch = existing and existing.branch or "",
    ahead_behind = existing and existing.ahead_behind or nil,
    entries = existing and existing.entries or {},
    total = existing and existing.total or 0,
    fetched_at = existing and existing.fetched_at or 0,
    loading = true,
  }

  vim.system({ "git", "-C", root, "status", "--porcelain=v1", "--branch" }, { text = true }, function(res)
    local branch = ""
    local ahead_behind = nil
    local entries = {}
    local total = 0

    if res.code == 0 and res.stdout then
      local first = true
      for line in res.stdout:gmatch "[^\r\n]+" do
        if first and vim.startswith(line, "## ") then
          first = false
          local header = line:sub(4)
          local unborn = header:match "^No commits yet on%s+([^%.%s]+)"
          local detached = header:match "^HEAD %(no branch%)"
          local br = unborn or (detached and "detached") or header:match "^([^%.%s]+)"
          branch = br or header
          local ab = header:match "%[(.-)%]"
          if ab and ab ~= "" then
            ahead_behind = ab
          end
        else
          first = false
          local xy = line:sub(1, 2)
          local file = vim.trim(line:sub(4))
          if file ~= "" then
            total = total + 1
            table.insert(entries, { xy = xy, file = file })
          end
        end
      end
    end

    vim.schedule(function()
      status_cache[root] = {
        branch = branch,
        ahead_behind = ahead_behind,
        entries = entries,
        total = total,
        fetched_at = os.time(),
        loading = false,
      }
      if Snacks and Snacks.dashboard and type(Snacks.dashboard.update) == "function" then
        pcall(Snacks.dashboard.update)
      end
    end)
  end)
end

local function get_working_tree(root)
  local entry = status_cache[root]
  local now = os.time()

  if not entry or (not entry.loading and now - entry.fetched_at >= STATUS_TTL_SECS) then
    fetch_status_async(root)
    entry = status_cache[root]
  end

  return entry, (entry and entry.loading == true and entry.fetched_at == 0)
end

--- Compact `Sessions (14d)` section showing a fixed-height scrollable window of
--- saved sessions with a 14-day per-repo git sparkline (or `no git` for non-git
--- sessions) and single-digit one-key restore.
---@param opts? { pane?: integer, indent?: number, padding?: number, limit?: integer, dir?: string, start_key?: integer }
---@return snacks.dashboard.Section
function M.sessions_section(opts)
  opts = opts or {}
  local pane = opts.pane or 2
  local indent = opts.indent or 2
  local limit = math.max(1, opts.limit or 5)
  session_page_size = limit
  local all_sessions = M.list_sessions()

  if #all_sessions == 0 then
    return {
      pane = pane,
      icon = " ",
      title = "Projects",
      section = "projects",
      limit = math.min(limit, 5),
      indent = indent,
      padding = opts.padding or 1,
    }
  end

  M.setup_highlights()
  local targets, active_idx = resolve_active_target(opts.dir)
  local active_root = active_idx > 0 and targets[active_idx].root or nil
  local max_offset = clamp_session_offset(all_sessions, limit)
  local first_shown = session_offset + 1
  local last_shown = math.min(#all_sessions, session_offset + limit)
  local sessions = vim.list_slice(all_sessions, first_shown, last_shown)
  local cal = build_calendar()

  local title
  if max_offset > 0 then
    local can_up = session_offset > 0
    local can_down = last_shown < #all_sessions
    title = {
      { ("Sessions (%dd) "):format(SPARKLINE_DAYS), hl = "SnacksDashboardTitle" },
      { ("(%d-%d/%d) "):format(first_shown, last_shown, #all_sessions), hl = "SnacksDashboardFooter" },
      { "▲", hl = can_up and "SnacksDashboardSpecial" or "SnacksGitHeat0" },
      { " ", hl = "SnacksDashboardFooter" },
      { "▼", hl = can_down and "SnacksDashboardSpecial" or "SnacksGitHeat0" },
      { "  ·  ", hl = "SnacksDashboardFooter" },
      { "{", hl = "SnacksDashboardKey" },
      { " up  ", hl = "SnacksDashboardFooter" },
      { "}", hl = "SnacksDashboardKey" },
      { " down", hl = "SnacksDashboardFooter" },
    }
  else
    title = ("Sessions (%dd)"):format(SPARKLINE_DAYS)
  end

  local items = {
    {
      pane = pane,
      icon = "󱌣 ",
      title = title,
      padding = 0,
    },
  }

  for i, session in ipairs(sessions) do
    local is_active = active_root ~= nil
      and session.repo_root ~= nil
      and vim.fs.normalize(session.repo_root) == active_root
    local desc = {
      {
        pad_right(session.name, SESSION_NAME_WIDTH) .. "  ",
        hl = is_active and "SnacksDashboardSpecial" or "SnacksDashboardFile",
      },
    }

    if session.repo_root then
      local counts, is_loading, no_user = M.get_counts(session.repo_root, cal.start_date)
      local _, _, scale_max = compute_stats(counts, cal)
      local recent_total = 0

      for _, date in ipairs(cal.recent_dates) do
        local c = counts[date] or 0
        recent_total = recent_total + c
        local level = heat_level(c, scale_max)
        table.insert(desc, { CELL_CHAR, hl = "SnacksGitHeat" .. level })
      end

      local count_text = is_loading and "   …" or (no_user and "   —" or string.format("%4d", recent_total))
      table.insert(desc, {
        count_text,
        hl = (not no_user and recent_total > 0) and "SnacksDashboardSpecial" or "SnacksDashboardFooter",
      })
    else
      local label = pad_right("· no git ·", SPARKLINE_DAYS * 2 + 4)
      table.insert(desc, { label, hl = "SnacksDashboardFooter" })
    end

    local session_path = session.path
    local key_idx = opts.start_key ~= nil and (opts.start_key + i - 1) or nil
    local item = {
      pane = pane,
      indent = indent,
      icon = is_active and "▸ " or "󰉋 ",
      desc = desc,
      padding = i == #sessions and (opts.padding or 1) or 0,
      action = function()
        require("auto-session").restore_session_file(session_path)
      end,
    }
    if key_idx ~= nil and key_idx >= 0 and key_idx <= 9 then
      item.key = tostring(key_idx)
    else
      item.autokey = true
    end
    table.insert(items, item)
  end

  return items
end

--- Return a snacks.dashboard 24-week Git activity heatmap section.
--- Inside a Git repository it focuses the current repo; outside a Git repository
--- it previews saved Git sessions and lets `[` / `]` cycle between them.
---@param opts? { pane?: integer, indent?: number, padding?: number, dir?: string }
---@return snacks.dashboard.Section?
function M.dashboard_section(opts)
  opts = opts or {}
  local targets, idx = resolve_active_target(opts.dir)
  if #targets == 0 then
    return nil
  end

  M.setup_highlights()

  local target = targets[idx]
  local cal = build_calendar()
  local counts, is_loading, no_user = M.get_counts(target.root, cal.start_date)
  local total, streak, scale_max = compute_stats(counts, cal)
  local indent = opts.indent or 2
  local pane = opts.pane or 2

  local title
  if #targets > 1 then
    title = {
      { "Git Activity ", hl = "SnacksDashboardTitle" },
      { ("(%d/%d) "):format(idx, #targets), hl = "SnacksDashboardFooter" },
      { target.name, hl = "SnacksDashboardSpecial" },
      { "  ·  ", hl = "SnacksDashboardFooter" },
      { "[", hl = "SnacksDashboardKey" },
      { " prev  ", hl = "SnacksDashboardFooter" },
      { "]", hl = "SnacksDashboardKey" },
      { " next", hl = "SnacksDashboardFooter" },
    }
  else
    title = ("Git Activity (%s · %dw)"):format(target.name, WEEKS)
  end

  local items = {
    {
      pane = pane,
      icon = "󰊢 ",
      title = title,
      padding = 0,
    },
    {
      pane = pane,
      indent = indent,
      text = {
        { "    " .. cal.month_row, hl = "SnacksDashboardFooter" },
      },
    },
  }

  for row = 1, 7 do
    local line = {
      { DAY_LABELS[row], hl = "SnacksDashboardFooter" },
    }
    for week = 1, WEEKS do
      local cell = cal.cells[row][week]
      if cell.future then
        table.insert(line, { EMPTY_CELL })
      else
        local level = heat_level(counts[cell.date] or 0, scale_max)
        table.insert(line, { CELL_CHAR, hl = "SnacksGitHeat" .. level })
      end
    end
    table.insert(items, {
      pane = pane,
      indent = indent,
      text = line,
    })
  end

  local summary = is_loading and "loading…"
    or (
      no_user and "no git user"
      or (streak > 0 and ("%d commits · %dd streak"):format(total, streak) or ("%d commits"):format(total))
    )

  table.insert(items, {
    pane = pane,
    indent = indent,
    padding = opts.padding or 1,
    text = {
      { "    Less ", hl = "SnacksDashboardFooter" },
      { CELL_CHAR, hl = "SnacksGitHeat0" },
      { CELL_CHAR, hl = "SnacksGitHeat1" },
      { CELL_CHAR, hl = "SnacksGitHeat2" },
      { CELL_CHAR, hl = "SnacksGitHeat3" },
      { CELL_CHAR, hl = "SnacksGitHeat4" },
      { "More  ·  ", hl = "SnacksDashboardFooter" },
      { summary, hl = "SnacksDashboardSpecial" },
    },
  })

  return items
end

--- Return a snacks.dashboard Recent Commits section synced with the currently
--- selected heatmap repository (`[` / `]`).
---@param opts? { pane?: integer, indent?: number, padding?: number, limit?: integer, dir?: string }
---@return snacks.dashboard.Section?
function M.recent_commits_section(opts)
  opts = opts or {}
  local targets, idx = resolve_active_target(opts.dir)
  if #targets == 0 then
    return nil
  end

  local target = targets[idx]
  local pane = opts.pane or 2
  local indent = opts.indent or 2
  local limit = opts.limit or 5
  local commits, is_loading = get_recent_commits(target.root, limit)

  local items = {
    {
      pane = pane,
      icon = " ",
      title = {
        { "Recent Commits ", hl = "SnacksDashboardTitle" },
        { "(" .. target.name .. ")", hl = "SnacksDashboardFooter" },
      },
      padding = 0,
    },
  }

  if is_loading then
    table.insert(items, {
      pane = pane,
      indent = indent,
      padding = opts.padding or 1,
      text = { { "loading…", hl = "SnacksDashboardFooter" } },
    })
    return items
  end

  if #commits == 0 then
    table.insert(items, {
      pane = pane,
      indent = indent,
      padding = opts.padding or 1,
      text = { { "No commits yet", hl = "SnacksDashboardFooter" } },
    })
    return items
  end

  for i, c in ipairs(commits) do
    local rel = pad_right(c.rel_time, 8)
    local subj = truncate_text(c.subject, 44)
    table.insert(items, {
      pane = pane,
      indent = indent,
      padding = i == #commits and (opts.padding or 1) or 0,
      text = {
        { c.hash .. " ", hl = "SnacksDashboardSpecial" },
        { rel .. " ", hl = "SnacksDashboardFooter" },
        { subj, hl = "SnacksDashboardFile" },
      },
    })
  end

  return items
end

local function status_hl(xy)
  if xy == "??" then
    return "SnacksDashboardFooter"
  end
  if xy:find("D", 1, true) then
    return "DiagnosticError"
  end
  if xy:find("A", 1, true) then
    return "DiagnosticOk"
  end
  return "DiagnosticWarn"
end

--- Return a snacks.dashboard Working Tree section synced with the currently
--- selected heatmap repository (`[` / `]`).
---@param opts? { pane?: integer, indent?: number, padding?: number, limit?: integer, dir?: string }
---@return snacks.dashboard.Section?
function M.working_tree_section(opts)
  opts = opts or {}
  local targets, idx = resolve_active_target(opts.dir)
  if #targets == 0 then
    return nil
  end

  local target = targets[idx]
  local pane = opts.pane or 2
  local indent = opts.indent or 2
  local limit = opts.limit or 5
  local status, is_loading = get_working_tree(target.root)

  local title = {
    { "Working Tree ", hl = "SnacksDashboardTitle" },
    { "(" .. target.name, hl = "SnacksDashboardFooter" },
  }
  if status and status.branch ~= "" then
    table.insert(title, { " · " .. status.branch, hl = "SnacksDashboardSpecial" })
  end
  if status and status.ahead_behind then
    table.insert(title, { " " .. status.ahead_behind, hl = "DiagnosticInfo" })
  end
  table.insert(title, { ")", hl = "SnacksDashboardFooter" })

  local items = {
    {
      pane = pane,
      icon = " ",
      title = title,
      padding = 0,
    },
  }

  if is_loading then
    table.insert(items, {
      pane = pane,
      indent = indent,
      padding = opts.padding or 1,
      text = { { "loading…", hl = "SnacksDashboardFooter" } },
    })
    return items
  end

  local entries = status and status.entries or {}
  if #entries == 0 then
    table.insert(items, {
      pane = pane,
      indent = indent,
      padding = opts.padding or 1,
      text = {
        { "● ", hl = "DiagnosticOk" },
        { "Clean working tree", hl = "SnacksDashboardFooter" },
      },
    })
    return items
  end

  local shown = #entries
  local overflow = 0
  if status.total > limit then
    shown = limit > 1 and math.min(#entries, limit - 1) or 0
    overflow = status.total - shown
  end
  for i = 1, shown do
    local e = entries[i]
    table.insert(items, {
      pane = pane,
      indent = indent,
      padding = (i == shown and overflow == 0) and (opts.padding or 1) or 0,
      text = {
        { e.xy .. " ", hl = status_hl(e.xy) },
        { truncate_text(e.file, 60), hl = "SnacksDashboardFile" },
      },
    })
  end

  if overflow > 0 then
    table.insert(items, {
      pane = pane,
      indent = indent,
      padding = opts.padding or 1,
      text = {
        {
          shown > 0 and ("… and %d more change%s"):format(overflow, overflow == 1 and "" or "s")
            or ("%d change%s"):format(overflow, overflow == 1 and "" or "s"),
          hl = "SnacksDashboardFooter",
        },
      },
    })
  end

  return items
end

return M
