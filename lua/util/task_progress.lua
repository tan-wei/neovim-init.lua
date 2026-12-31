local M = {}

local TASK_SPINNER_PREFIX = "task_progress:"
local DEFAULT_TASK_PATTERN = "dots"
local LINT_SPINNER_ID = "nvim_lint"

local configured_task_patterns = {}
local running_task_patterns = {}
local lint_spinner_configured = false
local lint_spinning = false

---@type table<string, { key: string, icon: string, label: string, pattern: string, started_at: integer, seq: integer }>
local active_tasks = {}
local task_seq = 0

---@type uv.uv_timer_t?
local lint_timer = nil

local function task_spinner_id(pattern)
  return TASK_SPINNER_PREFIX .. pattern
end

local function ensure_task_spinner(pattern)
  local ok, spinner = pcall(require, "spinner")
  if not ok then
    return nil
  end

  if not configured_task_patterns[pattern] then
    configured_task_patterns[pattern] = true
    spinner.config(task_spinner_id(pattern), {
      kind = "statusline",
      pattern = pattern,
      placeholder = "",
    })
  end

  return spinner
end

local function ensure_lint_spinner()
  local ok, spinner = pcall(require, "spinner")
  if not ok then
    return nil
  end

  if not lint_spinner_configured then
    lint_spinner_configured = true
    spinner.config(LINT_SPINNER_ID, {
      kind = "statusline",
      pattern = "bounce",
      initial_delay_ms = 200,
      placeholder = "",
    })
  end

  return spinner
end

local function sync_task_spinners()
  local needed = {}
  for _, entry in pairs(active_tasks) do
    needed[entry.pattern] = true
  end

  for pattern in pairs(needed) do
    if not running_task_patterns[pattern] then
      local spinner = ensure_task_spinner(pattern)
      if spinner then
        running_task_patterns[pattern] = true
        spinner.start(task_spinner_id(pattern))
      end
    end
  end

  for pattern in pairs(running_task_patterns) do
    if not needed[pattern] then
      running_task_patterns[pattern] = nil
      local spinner = ensure_task_spinner(pattern)
      if spinner then
        spinner.stop(task_spinner_id(pattern), true)
      end
    end
  end
end

local function format_elapsed(seconds)
  if seconds < 1 then
    return nil
  end

  if seconds < 60 then
    return ("%ds"):format(seconds)
  end

  return ("%dm%02ds"):format(math.floor(seconds / 60), seconds % 60)
end

local function ordered_tasks()
  local list = {}
  for _, entry in pairs(active_tasks) do
    table.insert(list, entry)
  end
  table.sort(list, function(a, b)
    return a.seq > b.seq
  end)
  return list
end

---@param key string
---@param opts { icon: string, label: string, pattern?: string }
function M.start(key, opts)
  task_seq = task_seq + 1
  active_tasks[key] = {
    key = key,
    icon = opts.icon or "",
    label = opts.label or key,
    pattern = opts.pattern or DEFAULT_TASK_PATTERN,
    started_at = os.time(),
    seq = task_seq,
  }

  sync_task_spinners()
end

---@param key string
function M.stop(key)
  if active_tasks[key] == nil then
    return
  end

  active_tasks[key] = nil
  sync_task_spinners()
end

function M.is_running()
  return next(active_tasks) ~= nil
end

---@param key string
---@return string
function M.frame(key)
  local entry = active_tasks[key]
  if not entry then
    return ""
  end

  local spinner = ensure_task_spinner(entry.pattern)
  if not spinner then
    return ""
  end

  return spinner.render(task_spinner_id(entry.pattern)) or ""
end

---@param opts? { show_label?: boolean, show_elapsed?: boolean }
---@return string
function M.status(opts)
  if next(active_tasks) == nil then
    return ""
  end

  local tasks = ordered_tasks()
  local primary = tasks[1]
  if not primary then
    return ""
  end

  local spinner = ensure_task_spinner(primary.pattern)
  local frame = ""
  if spinner then
    frame = spinner.render(task_spinner_id(primary.pattern)) or ""
    if frame == "" then
      return ""
    end
  end

  opts = opts or {}
  local parts = {}
  if frame ~= "" then
    table.insert(parts, frame)
  end
  if primary.icon ~= "" then
    table.insert(parts, primary.icon)
  end

  if opts.show_label ~= false then
    table.insert(parts, primary.label)
  end

  if opts.show_elapsed ~= false then
    local elapsed = format_elapsed(os.time() - primary.started_at)
    if elapsed then
      table.insert(parts, elapsed)
    end
    if #tasks > 1 then
      table.insert(parts, ("(+%d)"):format(#tasks - 1))
    end
  end

  return table.concat(parts, " ")
end

local function stop_lint_watch()
  if lint_timer then
    if not lint_timer:is_closing() then
      lint_timer:stop()
      lint_timer:close()
    end
    lint_timer = nil
  end

  if lint_spinning then
    lint_spinning = false
    local spinner = ensure_lint_spinner()
    if spinner then
      spinner.stop(LINT_SPINNER_ID, true)
    end
  end
end

local function poll_lint_running()
  local lint = package.loaded["lint"]
  if not lint or type(lint.get_running) ~= "function" then
    stop_lint_watch()
    return
  end

  local running = lint.get_running()
  if type(running) == "table" and #running > 0 then
    if not lint_spinning then
      local spinner = ensure_lint_spinner()
      if spinner then
        lint_spinning = true
        spinner.start(LINT_SPINNER_ID)
      end
    end
    return
  end

  stop_lint_watch()
end

function M.watch_lint()
  local lint = package.loaded["lint"]
  if not lint or type(lint.get_running) ~= "function" then
    return
  end

  local running = lint.get_running()
  if type(running) ~= "table" or #running == 0 then
    stop_lint_watch()
    return
  end

  poll_lint_running()

  if lint_timer and not lint_timer:is_closing() then
    return
  end

  lint_timer = vim.uv.new_timer()
  if not lint_timer then
    return
  end

  lint_timer:start(
    120,
    120,
    vim.schedule_wrap(function()
      poll_lint_running()
    end)
  )
end

---@param bufnr? integer
---@return string
function M.lint_spinner(bufnr)
  if not lint_spinning then
    return ""
  end

  local lint = package.loaded["lint"]
  if not lint or type(lint.get_running) ~= "function" then
    return ""
  end

  local running = lint.get_running(bufnr)
  if type(running) ~= "table" or #running == 0 then
    return ""
  end

  local spinner = ensure_lint_spinner()
  return spinner and spinner.render(LINT_SPINNER_ID) or ""
end

return M
