local M = {}

local SPINNER_ID = "overseer"

local initialized = false
local spinner_configured = false
local spinning = false

---@type table<integer, { started_at: integer, progress?: string }>
local task_meta = {}

---@type overseer.Task[]
local running_tasks = {}

local function ensure_spinner()
  local ok, spinner = pcall(require, "spinner")
  if not ok then
    return nil
  end

  if not spinner_configured then
    spinner_configured = true
    spinner.config(SPINNER_ID, {
      kind = "statusline",
      pattern = "dots",
      placeholder = "",
    })
  end

  return spinner
end

local function parse_progress(lines)
  if type(lines) ~= "table" then
    return nil
  end

  for i = #lines, 1, -1 do
    local line = lines[i]
    if type(line) == "string" and line ~= "" then
      -- Ninja / CMake build step progress: "[23/116] Building CXX object ..."
      local ratio = line:match "%[(%d+/%d+)%]"
      if ratio then
        return "[" .. ratio .. "]"
      end

      -- CMake Makefile percentage progress: "[ 42%] Building CXX object ..."
      local pct = line:match "^%[%s*(%d+%%)%]"
      if pct then
        return "[" .. pct .. "]"
      end
    end
  end

  return nil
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

local function clean_task_name(name)
  if type(name) ~= "string" then
    return "Task"
  end

  local compact = name:gsub("%s+", " "):match "^%s*(.-)%s*$"
  return compact ~= "" and compact or "Task"
end

local function task_icon(name)
  if type(name) == "string" and name:lower():match "^just%s" then
    return "󰖷"
  end

  return ""
end

local function truncate(text, max_len)
  if vim.fn.strchars(text) > max_len then
    return vim.fn.strcharpart(text, 0, max_len - 1) .. "…"
  end

  return text
end

local function sync_tasks()
  local ok_overseer, overseer = pcall(require, "overseer")
  if not ok_overseer then
    return
  end

  local active = overseer.list_tasks {
    status = "RUNNING",
    include_ephemeral = true,
  }
  running_tasks = active or {}

  local active_ids = {}
  for _, task in ipairs(running_tasks) do
    active_ids[task.id] = true
    if not task_meta[task.id] then
      task_meta[task.id] = {
        started_at = task.time_start or os.time(),
        progress = nil,
      }
      if type(task.subscribe) == "function" then
        task:subscribe("on_output_lines", function(t, lines)
          local meta = task_meta[t.id]
          if not meta then
            return true
          end

          local progress = parse_progress(lines)
          if progress then
            meta.progress = progress
          end
        end)
      end
    end
  end

  for id in pairs(task_meta) do
    if not active_ids[id] then
      task_meta[id] = nil
    end
  end

  if #running_tasks > 0 then
    if not spinning then
      local spinner = ensure_spinner()
      if spinner then
        spinning = true
        spinner.start(SPINNER_ID)
      end
    end
  elseif spinning then
    spinning = false
    local spinner = ensure_spinner()
    if spinner then
      spinner.stop(SPINNER_ID, true)
    end
  end
end

function M.setup()
  if initialized then
    return
  end

  initialized = true
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("UserOverseerSpinnerProgress", { clear = true }),
    pattern = "OverseerListUpdate",
    callback = sync_tasks,
  })
  sync_tasks()
end

function M.is_running()
  return #running_tasks > 0
end

---@param opts? { show_name?: boolean, show_detail?: boolean, max_name_len?: integer }
---@return string
function M.status(opts)
  if #running_tasks == 0 then
    return ""
  end

  local spinner = ensure_spinner()
  local frame = spinner and spinner.render(SPINNER_ID) or ""
  if frame == "" then
    return ""
  end

  opts = opts or {}
  local primary = running_tasks[1]
  local icon = task_icon(primary.name)
  if opts.show_name == false then
    return frame .. " " .. icon
  end

  local name = truncate(clean_task_name(primary.name), opts.max_name_len or 24)
  local parts = { frame, icon, name }

  if opts.show_detail ~= false then
    local meta = task_meta[primary.id]
    local detail = meta and (meta.progress or format_elapsed(os.time() - meta.started_at)) or nil
    if detail then
      table.insert(parts, detail)
    end
    if #running_tasks > 1 then
      table.insert(parts, ("(+%d)"):format(#running_tasks - 1))
    end
  end

  return table.concat(parts, " ")
end

return M
