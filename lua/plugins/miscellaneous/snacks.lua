---@type LazyPluginSpec
local M = {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
}

-- Keep all 8 lines padded to the exact same display width (70 cols) so
-- snacks.dashboard's per-line center alignment never shifts individual rows.
local NEOVIM_ASCII_HEADER = table.concat({
  [[                                                                    ]],
  [[      ████ ██████           █████      ██                     ]],
  [[     ███████████             █████                             ]],
  [[     █████████ ███████████████████ ███   ███████████   ]],
  [[    █████████  ███    █████████████ █████ ██████████████   ]],
  [[   █████████ ██████████ █████████ █████ █████ ████ █████   ]],
  [[ ███████████ ███    ███ █████████ █████ █████ ████ █████  ]],
  [[██████  █████████████████████ ████ █████ █████ ████ ██████ ]],
}, "\n")

local function find_dashboard_image()
  if type(vim.g.snacks_dashboard_image) == "string" and vim.g.snacks_dashboard_image ~= "" then
    local custom = vim.fn.expand(vim.g.snacks_dashboard_image)
    if vim.uv.fs_stat(custom) then
      return custom
    end
  end

  local assets_dir = vim.fs.joinpath(vim.fn.stdpath "config", "assets")
  for _, ext in ipairs { "png", "webp", "jpg", "jpeg", "gif" } do
    local candidate = vim.fs.joinpath(assets_dir, "dashboard." .. ext)
    if vim.uv.fs_stat(candidate) then
      return candidate
    end
  end

  return nil
end

local visual_header_is_tall = false
---@type table<integer, snacks.dashboard.Class>
local dashboards_by_buf = {}
---@type table<integer, { key?: string, pane: integer, pane_index: integer }>
local saved_cursor_by_buf = {}

---@param dash snacks.dashboard.Class?
local function register_dashboard(dash)
  if type(dash) == "table" and dash.buf and vim.api.nvim_buf_is_valid(dash.buf) then
    dashboards_by_buf[dash.buf] = dash
  end
end

---@param dash snacks.dashboard.Class
---@param item snacks.dashboard.Item
---@return { [1]: integer, [2]: integer }?
local function dashboard_item_cursor(dash, item)
  if not (item and item._ and dash.lines and dash.lines[item._.row]) then
    return nil
  end
  local col = dash.lines[item._.row]:find("[%w%d%p]", item._.col + 1)
  col = col or (item._.col + 1 + (item.indent and (item.indent + 1) or 0))
  return { item._.row, (col or item._.col + 1) - 1 }
end

local function save_dashboard_cursors()
  for buf, dash in pairs(dashboards_by_buf) do
    if not (vim.api.nvim_buf_is_valid(buf) and dash.win and vim.api.nvim_win_is_valid(dash.win)) then
      dashboards_by_buf[buf] = nil
      saved_cursor_by_buf[buf] = nil
    elseif dash.items and dash.lines then
      local pos = vim.api.nvim_win_get_cursor(dash.win)
      if dash.lines[pos[1]] then
        local item = dash:find(pos)
        if item and item._ and item.action then
          local pane = item._.pane
          local pane_index = 0
          for _, it in ipairs(dash.items) do
            if it._ and it._.pane == pane and it.action then
              pane_index = pane_index + 1
              if it == item then
                break
              end
            end
          end
          saved_cursor_by_buf[buf] = {
            key = item.key,
            pane = pane,
            pane_index = pane_index,
          }
        end
      end
    end
  end
end

local function restore_dashboard_cursors()
  for buf, saved in pairs(saved_cursor_by_buf) do
    saved_cursor_by_buf[buf] = nil
    local dash = dashboards_by_buf[buf]
    if dash and vim.api.nvim_buf_is_valid(buf) and dash.win and vim.api.nvim_win_is_valid(dash.win) and dash.items then
      local target = nil
      local pane_items = {}
      for _, it in ipairs(dash.items) do
        if it._ and it._.pane == saved.pane and it.action then
          table.insert(pane_items, it)
          if saved.key ~= nil and it.key == saved.key then
            target = it
          end
        end
      end
      if not target and #pane_items > 0 then
        local idx = math.max(1, math.min(saved.pane_index or 1, #pane_items))
        target = pane_items[idx]
      end

      local target_pos = target and dashboard_item_cursor(dash, target) or nil
      if target_pos then
        local cur = vim.api.nvim_win_get_cursor(dash.win)
        if cur[1] ~= target_pos[1] or cur[2] ~= target_pos[2] then
          vim.api.nvim_win_set_cursor(dash.win, target_pos)
          if vim.api.nvim_get_current_win() == dash.win then
            -- Sync snacks.dashboard's internal `last` cursor state immediately.
            pcall(vim.api.nvim_exec_autocmds, "CursorMoved", { buffer = buf, modeline = false })
          end
        end
      end
    end
  end
end

local function dashboard_visual_header()
  local profile = require "user.profile"
  if not profile.is_full() then
    visual_header_is_tall = false
    return { section = "header" }
  end

  local provider = require "util.provider"
  local image = find_dashboard_image()
  if image and provider.executable_exist "chafa" then
    visual_header_is_tall = true
    return {
      section = "terminal",
      cmd = {
        "chafa",
        image,
        "--format",
        "symbols",
        "--symbols",
        "vhalf",
        "--size",
        "60x16",
        "--stretch",
      },
      height = 16,
      padding = 1,
    }
  end

  local sprite_tool = provider.first_executable { "pokemon-colorscripts", "krabby" }
  if sprite_tool == "pokemon-colorscripts" then
    visual_header_is_tall = true
    return {
      section = "terminal",
      cmd = "pokemon-colorscripts --no-title -r 1,3,6",
      height = 16,
      random = 10,
      padding = 1,
    }
  end

  if sprite_tool == "krabby" then
    visual_header_is_tall = true
    return {
      section = "terminal",
      cmd = "krabby random --no-title",
      height = 16,
      random = 10,
      padding = 1,
    }
  end

  visual_header_is_tall = false
  return { section = "header" }
end

local function dashboard_footer(dash)
  register_dashboard(dash)
  local v = vim.version()
  -- Keep UTF-8 icons outside `os.date()` so Windows MSVC `strftime` does not fail.
  local datetime = " " .. os.date "%d-%m-%Y" .. "   " .. os.date "%H:%M:%S"
  local os_util = require "util.os"
  local platform = os_util.is_windows() and "" or os_util.is_macos() and "" or ""
  local stats = require("lazy").stats()
  local ms = math.floor(stats.startuptime * 100 + 0.5) / 100
  local colorscheme_count = #require("util.colorschemes").all()
  local profile = require "user.profile"
  local profile_text = profile.is_full() and "" or ("  [" .. profile.current() .. "]")

  return {
    {
      align = "center",
      padding = 0,
      text = {
        { ("%d"):format(stats.count), hl = "SnacksDashboardSpecial" },
        { " plugins  ", hl = "SnacksDashboardFooter" },
        { ("%d"):format(colorscheme_count), hl = "SnacksDashboardSpecial" },
        { " colorschemes  ", hl = "SnacksDashboardFooter" },
        { ("%s   %d.%d.%d"):format(platform, v.major, v.minor, v.patch), hl = "SnacksDashboardIcon" },
        { profile_text, hl = "SnacksDashboardSpecial" },
      },
    },
    {
      align = "center",
      padding = 1,
      text = {
        { datetime .. "  ", hl = "SnacksDashboardFooter" },
        { ("%d"):format(stats.loaded), hl = "SnacksDashboardSpecial" },
        { (" plugins loaded in %.2f ms"):format(ms), hl = "SnacksDashboardFooter" },
      },
    },
  }
end

local last_recent_count = 0

local function dashboard_recent_files()
  local in_git = Snacks and Snacks.git and Snacks.git.get_root() ~= nil
  local base = Snacks.dashboard.sections.recent_files {
    cwd = in_git,
    limit = 5,
  }()

  last_recent_count = #base
  if #base == 0 then
    return nil
  end

  local items = {
    {
      pane = 2,
      icon = " ",
      title = in_git and "Recent Files (Project)" or "Recent Files",
      padding = 0,
    },
  }

  for i, item in ipairs(base) do
    if type(item.file) == "string" and item.file ~= "" then
      local target_file = item.file
      item.action = function()
        require("util.session_open").open_files { target_file }
      end
    end
    item.pane = 2
    item.indent = 2
    item.autokey = nil
    item.key = tostring(i - 1)
    item.padding = i == #base and 1 or 0
    table.insert(items, item)
  end

  return items
end

local function dashboard_sessions()
  return require("util.git_heatmap").sessions_section {
    pane = 2,
    indent = 2,
    limit = 5,
    start_key = last_recent_count,
    padding = 1,
  }
end

local function dashboard_git_heatmap()
  return require("util.git_heatmap").dashboard_section {
    pane = 2,
    indent = 2,
    padding = 1,
  }
end

local function dashboard_recent_commits()
  return require("util.git_heatmap").recent_commits_section {
    pane = 2,
    indent = 2,
    -- Keep Pane 2's worst-case height <= Pane 1's height (50 with tall header,
    -- 43 with ASCII header) so cycling repos never shifts vertical centering.
    limit = visual_header_is_tall and 9 or 5,
    padding = 1,
  }
end

local function dashboard_working_tree()
  return require("util.git_heatmap").working_tree_section {
    pane = 2,
    indent = 2,
    limit = visual_header_is_tall and 7 or 4,
    padding = 1,
  }
end

local function dashboard_env_summary()
  return require("util.env_info").dashboard_section {
    pane = 2,
    indent = 2,
    padding = 1,
  }
end

local function dashboard_keys()
  local config_dir = vim.fn.stdpath "config"
  local has_medium = require("user.profile").at_least "medium"
  local keys = {
    { icon = " ", key = "e", desc = "New file", action = ":ene | startinsert" },
    { icon = " ", key = "f", desc = "Find file", action = ":FzfLua files" },
  }
  if has_medium then
    keys[#keys + 1] = {
      icon = "󰍉 ",
      key = "o",
      desc = "Smart open",
      action = function()
        local session_open = require "util.session_open"
        require("fzf-lua-frecency").frecency {
          cwd_only = false,
          actions = {
            default = session_open.fzf_default_action,
          },
        }
      end,
    }
  end
  vim.list_extend(keys, {
    { icon = " ", key = "p", desc = "Pickers", action = ":FzfLua builtin" },
    {
      icon = " ",
      key = "r",
      desc = "Recently used files",
      action = function()
        local session_open = require "util.session_open"
        require("fzf-lua").oldfiles {
          actions = {
            default = session_open.fzf_default_action,
          },
        }
      end,
    },
    { icon = " ", key = "z", desc = "Recently directories", action = ":FzfLua zoxide" },
  })
  if has_medium then
    keys[#keys + 1] = { icon = "󱌣 ", key = "s", desc = "Session picker", action = ":AutoSession search" }
  end
  vim.list_extend(keys, {
    { icon = "󱎸 ", key = "t", desc = "Find text", action = ":FzfLua live_grep" },
    {
      icon = " ",
      key = "c",
      desc = "Configuration",
      action = function()
        require("util.session_open").open_dir(config_dir, function()
          vim.cmd "FzfLua files"
        end)
      end,
    },
    {
      icon = " ",
      key = "C",
      desc = "Colorscheme",
      action = function()
        require("util.colorschemes").pick()
      end,
    },
    { icon = "󰋼 ", key = "i", desc = "Environment info", action = ":EnvInfo" },
    { icon = "󰒲 ", key = "L", desc = "Lazy", action = ":Lazy" },
  })
  if has_medium then
    keys[#keys + 1] = { icon = "󰏗 ", key = "m", desc = "Mason", action = ":Mason" }
  end
  vim.list_extend(keys, {
    { icon = "󰋖 ", key = "H", desc = "Help tags", action = ":FzfLua help_tags" },
    { icon = " ", key = "q", desc = "Quit Neovim", action = ":qa" },
  })
  return keys
end

--- Open snacks.dashboard when Neovim starts on an empty buffer alongside a
--- sidebar (e.g. NvimTree opened on `AutoSessionNoRestore` during VimEnter,
--- which causes Snacks' built-in UIEnter check to abort on `#wins ~= 1`).
local function maybe_open_dashboard_with_sidebar()
  if not (Snacks and Snacks.config and Snacks.config.dashboard and Snacks.config.dashboard.enabled) then
    return
  end
  if Snacks.dashboard.status.opened or vim.fn.argc(-1) > 0 then
    return
  end

  local uis = vim.api.nvim_list_uis()
  if #uis == 0 or (uis[1].stdout_tty and not uis[1].stdin_tty) then
    return
  end

  local main_wins = vim.tbl_filter(function(win)
    local buf = vim.api.nvim_win_get_buf(win)
    local ft = vim.bo[buf].filetype
    return vim.api.nvim_win_get_config(win).relative == "" and ft ~= "NvimTree" and not ft:find "^snacks"
  end, vim.api.nvim_list_wins())

  if #main_wins ~= 1 then
    return
  end

  local win = main_wins[1]
  local buf = vim.api.nvim_win_get_buf(win)
  if
    vim.api.nvim_buf_get_name(buf) ~= ""
    or vim.bo[buf].modified
    or vim.api.nvim_buf_line_count(buf) > 1
    or #(vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or "") > 0
  then
    return
  end

  Snacks.dashboard.status.opened = true
  Snacks.dashboard.status.reason = nil

  local saved_tabline = vim.o.showtabline
  vim.o.showtabline = 0

  local dashboard = Snacks.dashboard.open { buf = buf, win = win }
  local function restore_tabline()
    if saved_tabline ~= nil then
      if vim.o.showtabline == 0 and saved_tabline ~= 0 then
        vim.o.showtabline = saved_tabline
      end
      saved_tabline = nil
    end
  end

  vim.api.nvim_create_autocmd("User", {
    group = dashboard.augroup,
    pattern = "SnacksDashboardClosed",
    once = true,
    callback = vim.schedule_wrap(restore_tabline),
  })
end

M.opts = {
  bigfile = {
    enabled = true,
    notify = true,
    size = 1.5 * 1024 * 1024,
    line_length = 10000,
  },
  bufdelete = {
    enabled = true,
  },
  dashboard = {
    enabled = true,
    width = 70,
    pane_gap = 4,
    preset = {
      header = NEOVIM_ASCII_HEADER,
      keys = dashboard_keys(),
    },
    sections = require("user.profile").is_minimum() and {
      { section = "header" },
      { section = "keys", gap = 1, padding = 1 },
      dashboard_footer,
    } or {
      dashboard_visual_header,
      { section = "keys", gap = 1, padding = 1 },
      dashboard_footer,
      dashboard_recent_files,
      dashboard_sessions,
      dashboard_git_heatmap,
      dashboard_recent_commits,
      dashboard_working_tree,
      dashboard_env_summary,
    },
  },
  input = {
    enabled = true,
  },
  picker = {
    enabled = true,
  },
}

M.config = function(_, opts)
  require("snacks").setup(opts)

  local group = vim.api.nvim_create_augroup("UserSnacksDashboard", { clear = true })

  vim.api.nvim_create_autocmd("UIEnter", {
    group = group,
    once = true,
    callback = vim.schedule_wrap(maybe_open_dashboard_with_sidebar),
  })

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "AutoSessionNoRestore",
    once = true,
    callback = vim.schedule_wrap(maybe_open_dashboard_with_sidebar),
  })

  if require("user.profile").at_least "medium" then
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "SnacksDashboardOpened",
      callback = function()
        -- Bind `[` / `]` (cycle Git repo) and `{` / `}` (scroll Sessions window)
        -- directly on the main dashboard buffer (instead of via snacks item
        -- actions, which auto-close floating `<leader>A` dashboards).
        -- Note: snacks sets `filetype = "snacks_dashboard"` under `eventignore=all`,
        -- so we hook `User SnacksDashboardOpened` rather than `FileType`.
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_valid(buf) and vim.b[buf].snacks_main then
            vim.keymap.set("n", "[", function()
              require("util.git_heatmap").cycle_session(-1)
            end, { buffer = buf, nowait = true, silent = true, desc = "Previous session heatmap" })
            vim.keymap.set("n", "]", function()
              require("util.git_heatmap").cycle_session(1)
            end, { buffer = buf, nowait = true, silent = true, desc = "Next session heatmap" })
            vim.keymap.set("n", "{", function()
              require("util.git_heatmap").scroll_sessions(-1)
            end, { buffer = buf, nowait = true, silent = true, desc = "Scroll sessions up" })
            vim.keymap.set("n", "}", function()
              require("util.git_heatmap").scroll_sessions(1)
            end, { buffer = buf, nowait = true, silent = true, desc = "Scroll sessions down" })
          end
        end
      end,
    })
  end

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "SnacksDashboardUpdatePre",
    callback = save_dashboard_cursors,
  })

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "SnacksDashboardUpdatePost",
    callback = restore_dashboard_cursors,
  })

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "SnacksDashboardClosed",
    callback = function()
      for buf in pairs(dashboards_by_buf) do
        if not vim.api.nvim_buf_is_valid(buf) then
          dashboards_by_buf[buf] = nil
          saved_cursor_by_buf[buf] = nil
        end
      end
    end,
  })

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "LazyVimStarted",
    callback = function()
      if Snacks and Snacks.dashboard and Snacks.dashboard.update then
        pcall(Snacks.dashboard.update)
      end
    end,
  })

  -- Work around snacks.dashboard's `WinResized`/`VimResized` callback calling
  -- `nvim_win_get_width(self.win)` without checking `nvim_win_is_valid(self.win)`
  -- when Neovim exits or closes the dashboard window before `BufWipeout` fires.
  local function clear_dashboard_resize_autocmds()
    pcall(vim.api.nvim_clear_autocmds, {
      group = "snacks_dashboard",
      event = { "WinResized", "VimResized" },
    })
  end

  vim.api.nvim_create_autocmd({ "ExitPre", "VimLeavePre" }, {
    group = group,
    callback = clear_dashboard_resize_autocmds,
  })

  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(ev)
      local win = tonumber(ev.match)
      if not win or not vim.api.nvim_win_is_valid(win) then
        return
      end
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.api.nvim_buf_is_valid(buf) and vim.b[buf].snacks_main then
        clear_dashboard_resize_autocmds()
      end
    end,
  })
end

return M
