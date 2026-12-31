-- Measure headless Neovim startup baseline with `--startuptime` and print a
-- concise summary (plus a Markdown section in $GITHUB_STEP_SUMMARY on CI).
local iterations = tonumber(vim.env.STARTUPTIME_RUNS) or 3
if iterations < 1 then
  iterations = 1
end

local top_n = tonumber(vim.env.STARTUPTIME_TOP) or 8

local function parse_startuptime(path)
  local lines = vim.fn.readfile(path)
  local total_ms = nil
  local entries = {}

  for _, line in ipairs(lines) do
    -- Format: "<clock_ms>  <self+sourced_ms>  <self_ms>: <description>"
    -- or:     "<clock_ms>  <elapsed_ms>: <description>"
    local clock_s, self_plus_s, self_s, desc = line:match "^%s*(%d+%.%d+)%s+(%d+%.%d+)%s+(%d+%.%d+):%s*(.+)$"
    if clock_s then
      table.insert(entries, {
        clock = tonumber(clock_s),
        total = tonumber(self_plus_s),
        self_ms = tonumber(self_s),
        desc = vim.trim(desc),
      })
    else
      local ev_clock_s, ev_elapsed_s, ev_desc = line:match "^%s*(%d+%.%d+)%s+(%d+%.%d+):%s*(.+)$"
      if ev_clock_s then
        local trimmed = vim.trim(ev_desc)
        if trimmed:find("NVIM STARTED", 1, true) then
          total_ms = tonumber(ev_clock_s)
        else
          table.insert(entries, {
            clock = tonumber(ev_clock_s),
            total = tonumber(ev_elapsed_s),
            self_ms = tonumber(ev_elapsed_s),
            desc = trimmed,
          })
        end
      end
    end
  end

  if not total_ms and #entries > 0 then
    total_ms = entries[#entries].clock
  end

  table.sort(entries, function(a, b)
    return a.self_ms > b.self_ms
  end)

  return total_ms or 0, entries
end

local function shorten_desc(desc)
  local data_dir = vim.fs.normalize(vim.fn.stdpath "data")
  local config_dir = vim.fs.normalize(vim.fn.stdpath "config")
  local normalized = desc:gsub("\\", "/")
  normalized = normalized:gsub(vim.pesc(data_dir .. "/lazy/"), "lazy/")
  normalized = normalized:gsub(vim.pesc(config_dir .. "/"), "config/")
  if #normalized > 90 then
    normalized = normalized:sub(1, 87) .. "..."
  end
  return normalized
end

local function script_path()
  local source = debug.getinfo(1, "S").source
  if source:sub(1, 1) == "@" then
    return source:sub(2)
  end
  error "Unable to determine script path"
end

local repo_root = vim.fn.fnamemodify(script_path(), ":p:h:h")
local preinit_path = vim.fs.joinpath(repo_root, "scripts", "bootstrap_preinit.lua")

local tmp_dir = vim.fn.tempname()
vim.fn.mkdir(tmp_dir, "p")

local runs = {}
for i = 1, iterations do
  local log_path = vim.fs.joinpath(tmp_dir, string.format("startuptime-%d.log", i))
  local cmd = { vim.v.progpath, "--headless" }
  if vim.uv.fs_stat(preinit_path) ~= nil then
    table.insert(cmd, "--cmd")
    table.insert(cmd, "lua dofile(" .. vim.inspect(preinit_path) .. ")")
  end
  table.insert(cmd, "--startuptime")
  table.insert(cmd, log_path)
  table.insert(cmd, "+qa!")
  local res = vim.system(cmd, { text = true }):wait()
  if res.code ~= 0 then
    pcall(vim.fn.delete, tmp_dir, "rf")
    io.stderr:write(string.format("startuptime: run %d failed (exit %d)\n%s\n", i, res.code, res.stderr or ""))
    os.exit(res.code)
  end

  local total_ms, entries = parse_startuptime(log_path)
  table.insert(runs, { index = i, total_ms = total_ms, entries = entries })
end

pcall(vim.fn.delete, tmp_dir, "rf")

table.sort(runs, function(a, b)
  return a.total_ms < b.total_ms
end)

local min_run = runs[1]
local median_run = runs[math.ceil(#runs / 2)]
local max_run = runs[#runs]
local tier = vim.env.NVIM_TIER or "full"
local label = vim.env.CI_RUNNER_LABEL or string.format("%s (%s)", vim.uv.os_uname().sysname, vim.uv.os_uname().machine)

io.stdout:write(
  string.format(
    "[startuptime] %s | tier=%s | runs=%d | min=%.2fms | median=%.2fms | max=%.2fms\n",
    label,
    tier,
    iterations,
    min_run.total_ms,
    median_run.total_ms,
    max_run.total_ms
  )
)

local limit = math.min(top_n, #median_run.entries)
io.stdout:write(string.format("[startuptime] Top %d self-time entries (median run):\n", limit))
for i = 1, limit do
  local e = median_run.entries[i]
  io.stdout:write(string.format("  %2d. %7.2f ms (total %7.2f ms)  %s\n", i, e.self_ms, e.total, shorten_desc(e.desc)))
end
io.stdout:flush()

local summary_path = vim.env.GITHUB_STEP_SUMMARY
if type(summary_path) == "string" and summary_path ~= "" then
  local md = {
    string.format("#### Startup baseline — %s (`tier: %s`)", label, tier),
    "",
    string.format(
      "- **Runs**: `%d` · **Min**: `%.2f ms` · **Median**: `%.2f ms` · **Max**: `%.2f ms`",
      iterations,
      min_run.total_ms,
      median_run.total_ms,
      max_run.total_ms
    ),
    "",
    "<details>",
    string.format("<summary>Top %d self-time startup entries (median run)</summary>", limit),
    "",
    "| # | Self (ms) | Total (ms) | Event / File |",
    "| --- | ---: | ---: | --- |",
  }
  for i = 1, limit do
    local e = median_run.entries[i]
    local safe_desc = shorten_desc(e.desc):gsub("|", "\\|")
    table.insert(md, string.format("| %d | %.2f | %.2f | `%s` |", i, e.self_ms, e.total, safe_desc))
  end
  table.insert(md, "")
  table.insert(md, "</details>")
  table.insert(md, "")

  local f = io.open(summary_path, "a")
  if f then
    f:write(table.concat(md, "\n"))
    f:close()
  end
end
