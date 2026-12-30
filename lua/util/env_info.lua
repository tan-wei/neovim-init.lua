local M = {}

local NS = vim.api.nvim_create_namespace "user_env_info"

-- Non-probe metadata/helper functions that should not be displayed as
-- zero-arg capability probes when reflecting over util modules.
local IGNORED_EXPORTS = {
  provider = {
    tracked_executables = true,
  },
}

---@type string[]?
local cached_scanned_executables = nil

---@param text string
---@param width integer
---@return string
local function pad_right(text, width)
  local len = vim.fn.strdisplaywidth(text)
  if len >= width then
    return text
  end
  return text .. (" "):rep(width - len)
end

---@param name string
---@return integer
local function probe_sort_rank(name)
  if name:match "^get_" or name == "open_cmd" then
    return 1
  end
  if name:match "^supports_" or name:match "^has_" or name:match "_support$" then
    return 2
  end
  if name:match "^is_" then
    return 3
  end
  return 4
end

--- Reflect over all exported zero-argument functions on `mod`, evaluate each
--- safely, and return them sorted by semantic group. Any future 0-arg probe
--- added to `util.os`, `util.client`, or `util.provider` is picked up
--- automatically without modifying this module.
---@param mod table
---@param ignored? table<string, boolean>
---@return { name: string, value: any, err?: string }[]
local function collect_module_probes(mod, ignored)
  local results = {}
  for name, fn in pairs(mod) do
    if type(name) == "string" and type(fn) == "function" and not (ignored and ignored[name]) then
      local info = debug.getinfo(fn, "u")
      if info and info.nparams == 0 and not info.isvararg then
        local ok, val = pcall(fn)
        local entry = { name = name }
        if ok then
          entry.value = val
        else
          entry.err = tostring(val)
        end
        table.insert(results, entry)
      end
    end
  end

  table.sort(results, function(a, b)
    local ra, rb = probe_sort_rank(a.name), probe_sort_rank(b.name)
    if ra ~= rb then
      return ra < rb
    end
    return a.name < b.name
  end)

  return results
end

---@param bin string
---@param os_util table
---@return boolean
local function is_relevant_for_platform(bin, os_util)
  if type(bin) ~= "string" or bin == "" then
    return false
  end

  local is_win_exe = bin:lower():match "%.exe$" ~= nil
  local is_win_path = bin:match "^[A-Za-z]:[\\/]" ~= nil
  local is_wsl_mnt = bin:match "^/mnt/[a-z]/" ~= nil
  local is_macos_app = bin:match "^/Applications/" ~= nil

  if is_win_path then
    return os_util.is_windows()
  end
  if is_wsl_mnt then
    return os_util.is_wsl()
  end
  if is_macos_app then
    return os_util.is_macos()
  end
  if is_win_exe then
    return os_util.is_windows() or os_util.is_wsl()
  end
  if bin:sub(1, 1) == "/" then
    return not os_util.is_windows()
  end

  return true
end

--- Scan `lua/` on demand for string literals passed to `provider.executable_*`
--- / `provider.first_executable` so lazy-loaded plugins are also reflected
--- before they load, without maintaining a hardcoded duplicate list.
---@return string[]
local function scan_config_executables()
  if cached_scanned_executables then
    return cached_scanned_executables
  end

  local found = {}
  local lua_dir = vim.fs.joinpath(vim.fn.stdpath "config", "lua")
  if vim.fn.isdirectory(lua_dir) == 1 then
    for path, ftype in vim.fs.dir(lua_dir, { depth = 8 }) do
      if ftype == "file" and path:match "%.lua$" and path ~= "util/provider.lua" and path ~= "util/env_info.lua" then
        local full = vim.fs.joinpath(lua_dir, path)
        local ok, lines = pcall(vim.fn.readfile, full)
        if ok and type(lines) == "table" then
          local content = table.concat(lines, "\n")
          for bin in content:gmatch "executable_exist%s*%(?%s*[\"']([^\"']+)[\"']" do
            found[bin] = true
          end
          for bin in content:gmatch "executable_path%s*%(?%s*[\"']([^\"']+)[\"']" do
            found[bin] = true
          end
          for tbl in content:gmatch "first_executable%s*%(?%s*(%b{})" do
            for bin in tbl:gmatch "[\"']([^\"']+)[\"']" do
              found[bin] = true
            end
            for bin in tbl:gmatch "%[%[(.-)%]%]" do
              found[bin] = true
            end
          end
          -- Also pick up declarative linter executable specs (`executable = "..."`).
          if path == "plugins/linter/nvim-lint.lua" then
            for bin in content:gmatch "executable%s*=%s*[\"']([^\"']+)[\"']" do
              found[bin] = true
            end
          end
        end
      end
    end
  end

  local list = vim.tbl_keys(found)
  table.sort(list)
  cached_scanned_executables = list
  return list
end

---@return { name: string, value: any }[]
local function collect_config_probes()
  local ok_prof, prof = pcall(require, "user.profile")
  local ok_cfg, cfg = pcall(require, "user.config")
  local tier, src = "full", "default"
  if ok_prof and type(prof.resolve) == "function" then
    tier, src = prof.resolve()
  end

  local local_path = vim.fs.joinpath(vim.fn.stdpath "config", "lua", "user", "local.lua")
  local probes = {
    { name = "profile", value = string.format("%s (%s)", tier, src) },
    { name = "local_lua", value = vim.uv.fs_stat(local_path) ~= nil },
  }

  if ok_cfg and type(cfg) == "table" then
    local ordered_keys = {
      "completion_engine",
      "icon_provider",
      "indent_scope_mode",
      "colorful_winsep_color_mode",
      "rainbow_delimiters_color_strategy",
      "dashboard_open_nvim_tree",
      "restore_overseer_tasks",
    }
    for _, key in ipairs(ordered_keys) do
      if cfg[key] ~= nil then
        table.insert(probes, { name = key, value = cfg[key] })
      end
    end
  end

  local real_icons_active = package.loaded["real-icons"] ~= nil
  if real_icons_active then
    local ok_ri, ri = pcall(require, "real-icons")
    if ok_ri and type(ri.backend) == "function" then
      table.insert(probes, { name = "real_icons_backend", value = ri.backend() })
    end
  end

  return probes
end

---@param refresh_scan? boolean
---@return { config: table[], os: table[], client: table[], provider_caps: table[], executables: { name: string, exists: boolean, path?: string }[] }
function M.collect(refresh_scan)
  if refresh_scan then
    cached_scanned_executables = nil
  end

  local os_util = require "util.os"
  local client = require "util.client"
  local provider = require "util.provider"

  local merged = {}
  for _, bin in ipairs(provider.tracked_executables()) do
    if is_relevant_for_platform(bin, os_util) then
      merged[bin] = true
    end
  end
  for _, bin in ipairs(scan_config_executables()) do
    if is_relevant_for_platform(bin, os_util) then
      merged[bin] = true
    end
  end

  local executables = {}
  for bin in pairs(merged) do
    local exists = provider.executable_exist(bin, { track = false })
    local resolved = exists and provider.executable_path(bin, { track = false }) or nil
    table.insert(executables, {
      name = bin,
      exists = exists,
      path = resolved,
    })
  end

  table.sort(executables, function(a, b)
    if a.exists ~= b.exists then
      return a.exists
    end
    return a.name < b.name
  end)

  return {
    config = collect_config_probes(),
    os = collect_module_probes(os_util, IGNORED_EXPORTS.os),
    client = collect_module_probes(client, IGNORED_EXPORTS.client),
    provider_caps = collect_module_probes(provider, IGNORED_EXPORTS.provider),
    executables = executables,
  }
end

---@param data table
---@param width integer
---@return string[] lines, { row: integer, col: integer, end_col: integer, hl: string }[] highlights
local function render_report(data, width)
  local lines = {}
  local hls = {}
  local inner_w = math.max(52, width - 4)
  local divider = "  " .. ("─"):rep(inner_w)

  local function add_line(segments)
    local row = #lines
    local parts = {}
    local col = 0
    for _, seg in ipairs(segments) do
      local text = seg[1]
      table.insert(parts, text)
      if seg[2] then
        table.insert(hls, {
          row = row,
          col = col,
          end_col = col + #text,
          hl = seg[2],
        })
      end
      col = col + #text
    end
    table.insert(lines, table.concat(parts))
  end

  local function add_section_header(icon, title, subtitle)
    if #lines > 0 then
      table.insert(lines, "")
    end
    add_line {
      { "  " .. icon .. " ", "Special" },
      { title, "Title" },
      { "  " .. subtitle, "Comment" },
    }
    add_line { { divider, "FloatBorder" } }
  end

  local function add_probe_rows(probes)
    local key_w = 26
    for _, item in ipairs(probes) do
      key_w = math.max(key_w, vim.fn.strdisplaywidth(item.name) + 2)
    end

    for _, item in ipairs(probes) do
      local key_col = "    " .. pad_right(item.name, key_w)
      if item.err then
        add_line {
          { key_col, "Identifier" },
          { "✗ error: " .. item.err, "DiagnosticError" },
        }
      elseif type(item.value) == "boolean" then
        add_line {
          { key_col, "Identifier" },
          { item.value and "✓ true" or "✗ false", item.value and "DiagnosticOk" or "Comment" },
        }
      elseif type(item.value) == "number" then
        add_line {
          { key_col, "Identifier" },
          { tostring(item.value), "Number" },
        }
      else
        add_line {
          { key_col, "Identifier" },
          { tostring(item.value), "String" },
        }
      end
    end
  end

  add_section_header("󰒓", "Config & Profile", "(lua/user/config.lua)")
  add_probe_rows(data.config)

  add_section_header("󰌢", "OS", "(lua/util/os.lua)")
  add_probe_rows(data.os)

  add_section_header("󰆍", "Client", "(lua/util/client.lua)")
  add_probe_rows(data.client)

  add_section_header("󰏗", "Provider Capabilities", "(lua/util/provider.lua)")
  add_probe_rows(data.provider_caps)

  local avail = 0
  for _, item in ipairs(data.executables) do
    if item.exists then
      avail = avail + 1
    end
  end

  add_section_header("󰘳", "Provider Executables", ("(%d/%d available)"):format(avail, #data.executables))

  local bin_w = 22
  for _, item in ipairs(data.executables) do
    local display_name = item.name:match "^/Applications/" and vim.fs.basename(item.name) or item.name
    bin_w = math.max(bin_w, math.min(30, vim.fn.strdisplaywidth(display_name) + 2))
  end

  for _, item in ipairs(data.executables) do
    local display_name = item.name:match "^/Applications/" and vim.fs.basename(item.name) or item.name
    if item.exists then
      add_line {
        { "    ✓  ", "DiagnosticOk" },
        { pad_right(display_name, bin_w), "Identifier" },
        { item.path or item.name, "Directory" },
      }
    else
      add_line {
        { "    ✗  ", "Comment" },
        { pad_right(display_name, bin_w), "Comment" },
        { "not found", "DiagnosticWarn" },
      }
    end
  end

  table.insert(lines, "")
  return lines, hls
end

---@param buf integer
---@param width integer
---@param refresh_scan? boolean
local function populate_buffer(buf, width, refresh_scan)
  local data = M.collect(refresh_scan)
  local lines, hls = render_report(data, width)

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_clear_namespace(buf, NS, 0, -1)
  for _, hl in ipairs(hls) do
    vim.api.nvim_buf_set_extmark(buf, NS, hl.row, hl.col, {
      end_col = hl.end_col,
      hl_group = hl.hl,
    })
  end
  vim.bo[buf].modifiable = false
end

function M.open()
  local width = math.min(92, math.max(66, math.floor(vim.o.columns * 0.75)))
  local height = math.min(44, math.max(20, math.floor(vim.o.lines * 0.8)))

  if Snacks and Snacks.win then
    local win = Snacks.win {
      title = " 󰍉 Environment Inspector ",
      title_pos = "center",
      footer = " [r] refresh   [q / <Esc>] close ",
      footer_pos = "center",
      border = "rounded",
      width = width,
      height = height,
      bo = {
        buftype = "nofile",
        bufhidden = "wipe",
        filetype = "envinfo",
        swapfile = false,
      },
      wo = {
        cursorline = true,
        number = false,
        relativenumber = false,
        signcolumn = "no",
        wrap = false,
      },
      keys = {
        q = "close",
        ["<esc>"] = "close",
        r = function(self)
          populate_buffer(self.buf, width, true)
        end,
      },
    }
    populate_buffer(win.buf, width, false)
    return win
  end

  -- Fallback to a plain floating window when snacks.nvim is unavailable.
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "envinfo"
  populate_buffer(buf, width, false)

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " 󰍉 Environment Inspector ",
    title_pos = "center",
  })
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, silent = true, nowait = true })
  vim.keymap.set("n", "<esc>", "<cmd>close<cr>", { buffer = buf, silent = true, nowait = true })
  vim.keymap.set("n", "r", function()
    populate_buffer(buf, width, true)
  end, { buffer = buf, silent = true, nowait = true })
  return win
end

local DASHBOARD_CLI_TOOLS = {
  { label = "git", bin = "git" },
  { label = "rg", bin = "rg" },
  { label = "fd", bin = "fd" },
  { label = "fzf", bin = "fzf" },
  { label = "cmake", bin = "cmake" },
  { label = "ninja", bin = "ninja" },
}

local DASHBOARD_DEV_TOOLS = {
  { label = "clangd", bin = "clangd" },
  { label = "ccls", bin = "ccls" },
  { label = "rust-ls", bin = "rust-analyzer" },
  { label = "basedpyright", bin = "basedpyright-langserver" },
  { label = "ruff", bin = "ruff" },
  { label = "lua-ls", bin = "lua-language-server" },
  { label = "just", bin = "just" },
}

local function format_tool_row(prefix, tools, provider)
  local available = {}
  local missing = {}
  for _, tool in ipairs(tools) do
    if provider.executable_exist(tool.bin) then
      table.insert(available, tool.label)
    else
      table.insert(missing, tool.label)
    end
  end

  local ok_count = #available
  local total = #tools
  local all_ok = #missing == 0

  local chunks = {
    { pad_right(prefix, 6), hl = "SnacksDashboardFooter" },
    { ("%d/%d"):format(ok_count, total), hl = all_ok and "DiagnosticOk" or "DiagnosticWarn" },
    { " · ", hl = "SnacksDashboardFooter" },
  }

  if all_ok then
    table.insert(chunks, { table.concat(available, " · "), hl = "SnacksDashboardFooter" })
  else
    table.insert(chunks, { "missing: " .. table.concat(missing, ", "), hl = "DiagnosticError" })
  end

  return chunks
end

--- Return a compact snacks.dashboard Environment summary section.
---@param opts? { pane?: integer, indent?: number, padding?: number }
---@return snacks.dashboard.Section
function M.dashboard_section(opts)
  opts = opts or {}
  local pane = opts.pane or 2
  local indent = opts.indent or 2
  local os_util = require "util.os"
  local client_util = require "util.client"
  local provider = require "util.provider"

  local uname = vim.uv.os_uname() or {}
  local os_label = os_util.is_macos() and "macOS"
    or os_util.is_windows() and "Windows"
    or os_util.is_wsl() and "WSL"
    or os_util.get_os_name()
  local arch = uname.machine and (" (" .. uname.machine .. ")") or ""
  local client_name = client_util.get_client() or "unknown"
  local cpus = os_util.get_cpu_count()

  local host_chunks = {
    { pad_right("Host", 6), hl = "SnacksDashboardFooter" },
    { os_label .. arch, hl = "SnacksDashboardSpecial" },
    { "  ·  ", hl = "SnacksDashboardFooter" },
    { client_name, hl = "SnacksDashboardFile" },
  }
  if cpus then
    table.insert(host_chunks, { "  ·  ", hl = "SnacksDashboardFooter" })
    table.insert(host_chunks, { ("%d CPUs"):format(cpus), hl = "SnacksDashboardFooter" })
  end

  local tier = require("user.profile").current()
  local tier_hl = tier == "minimum" and "DiagnosticWarn" or tier == "medium" and "DiagnosticInfo" or "DiagnosticOk"
  table.insert(host_chunks, { "  ·  ", hl = "SnacksDashboardFooter" })
  table.insert(host_chunks, { tier, hl = tier_hl })

  return {
    {
      pane = pane,
      icon = "󰋼 ",
      title = {
        { "Environment", hl = "SnacksDashboardTitle" },
        { "  ·  ", hl = "SnacksDashboardFooter" },
        { "i", hl = "SnacksDashboardKey" },
        { " details", hl = "SnacksDashboardFooter" },
      },
      padding = 0,
    },
    {
      pane = pane,
      indent = indent,
      text = host_chunks,
    },
    {
      pane = pane,
      indent = indent,
      text = format_tool_row("CLI", DASHBOARD_CLI_TOOLS, provider),
    },
    {
      pane = pane,
      indent = indent,
      padding = opts.padding or 1,
      text = format_tool_row("Dev", DASHBOARD_DEV_TOOLS, provider),
    },
  }
end

---@param value any
---@return string
local function format_md_value(value, err)
  if err then
    return ("`error: %s`"):format(tostring(err):gsub("`", "'"))
  end
  if type(value) == "boolean" then
    return value and "✓ `true`" or "✗ `false`"
  end
  return ("`%s`"):format(tostring(value):gsub("`", "'"))
end

---@param data? table
---@param width? integer
---@return string
function M.format_text(data, width)
  local report_data = data or M.collect(true)
  local lines = render_report(report_data, width or 96)
  return table.concat(lines, "\n")
end

---@param data? table
---@return string
function M.format_markdown(data)
  local report_data = data or M.collect(true)
  local out = {}

  local function add_probe_table(title, probes)
    table.insert(out, "#### " .. title)
    table.insert(out, "")
    table.insert(out, "| Probe | Value |")
    table.insert(out, "| --- | --- |")
    for _, item in ipairs(probes) do
      table.insert(out, ("| `%s` | %s |"):format(item.name, format_md_value(item.value, item.err)))
    end
    table.insert(out, "")
  end

  add_probe_table("Config & Profile (`lua/user/config.lua`)", report_data.config)
  add_probe_table("OS (`lua/util/os.lua`)", report_data.os)
  add_probe_table("Client (`lua/util/client.lua`)", report_data.client)
  add_probe_table("Provider Capabilities (`lua/util/provider.lua`)", report_data.provider_caps)

  local avail = 0
  for _, item in ipairs(report_data.executables) do
    if item.exists then
      avail = avail + 1
    end
  end

  table.insert(
    out,
    ("<details>\n<summary>Provider Executables (%d/%d available)</summary>\n"):format(avail, #report_data.executables)
  )
  table.insert(out, "| Executable | Status | Path |")
  table.insert(out, "| --- | --- | --- |")
  for _, item in ipairs(report_data.executables) do
    local display_name = item.name:match "^/Applications/" and vim.fs.basename(item.name) or item.name
    local status = item.exists and "✓" or "✗"
    local path_cell = item.path and ("`%s`"):format(item.path:gsub("`", "'")) or "—"
    table.insert(out, ("| `%s` | %s | %s |"):format(display_name, status, path_cell))
  end
  table.insert(out, "\n</details>\n")

  return table.concat(out, "\n")
end

return M
