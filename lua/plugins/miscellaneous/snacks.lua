---@type LazyPluginSpec
local M = {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
}

local NEOVIM_ASCII_HEADER = table.concat({
  [[                                                                    ]],
  [[       ████ ██████           █████      ██                    ]],
  [[      ███████████             █████                            ]],
  [[      █████████ ███████████████████ ███   ███████████  ]],
  [[     █████████  ███    █████████████ █████ ██████████████  ]],
  [[    █████████ ██████████ █████████ █████ █████ ████ █████  ]],
  [[  ███████████ ███    ███ █████████ █████ █████ ████ █████ ]],
  [[ ██████  █████████████████████ ████ █████ █████ ████ ██████]],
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

local function dashboard_visual_header()
  local image = find_dashboard_image()
  if image and vim.fn.executable "chafa" == 1 then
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

  if vim.fn.executable "pokemon-colorscripts" == 1 then
    return {
      section = "terminal",
      cmd = "pokemon-colorscripts --no-title -r 1,3,6",
      height = 16,
      random = 10,
      padding = 1,
    }
  end

  if vim.fn.executable "krabby" == 1 then
    return {
      section = "terminal",
      cmd = "krabby random --no-title",
      height = 16,
      random = 10,
      padding = 1,
    }
  end

  return { section = "header" }
end

local function dashboard_footer()
  local v = vim.version()
  -- Keep UTF-8 icons outside `os.date()` so Windows MSVC `strftime` does not fail.
  local datetime = " " .. os.date "%d-%m-%Y" .. "   " .. os.date "%H:%M:%S"
  local os_util = require "util.os"
  local platform = os_util.is_windows() and "" or os_util.is_macos() and "" or ""
  local stats = require("lazy").stats()
  local ms = math.floor(stats.startuptime * 100 + 0.5) / 100
  local colorscheme_count = #require("util.colorschemes").all()

  return {
    align = "center",
    padding = { 0, 1 },
    text = {
      { ("%d"):format(stats.count), hl = "SnacksDashboardSpecial" },
      { " plugins  ", hl = "SnacksDashboardFooter" },
      { ("%d"):format(colorscheme_count), hl = "SnacksDashboardSpecial" },
      { " colorschemes  ", hl = "SnacksDashboardFooter" },
      { ("%s   %d.%d.%d"):format(platform, v.major, v.minor, v.patch), hl = "SnacksDashboardIcon" },
      { ("  %s  "):format(datetime), hl = "SnacksDashboardFooter" },
      { ("%d"):format(stats.loaded), hl = "SnacksDashboardSpecial" },
      { (" loaded in %.2f ms"):format(ms), hl = "SnacksDashboardFooter" },
    },
  }
end

local function dashboard_recent_files()
  local in_git = Snacks and Snacks.git and Snacks.git.get_root() ~= nil
  return {
    pane = 2,
    icon = " ",
    title = in_git and "Recent Files (Project)" or "Recent Files",
    section = "recent_files",
    cwd = in_git,
    limit = 6,
    indent = 2,
    padding = 1,
  }
end

local function dashboard_keys()
  local config_dir = vim.fn.stdpath "config"
  return {
    { icon = " ", key = "e", desc = "New file", action = ":ene | startinsert" },
    { icon = " ", key = "f", desc = "Find file", action = ":FzfLua files" },
    {
      icon = "󰍉 ",
      key = "o",
      desc = "Smart open",
      action = function()
        require("fzf-lua-frecency").frecency { cwd_only = true }
      end,
    },
    { icon = " ", key = "p", desc = "Pickers", action = ":FzfLua builtin" },
    { icon = " ", key = "r", desc = "Recently used files", action = ":FzfLua oldfiles" },
    { icon = " ", key = "z", desc = "Recently directories", action = ":FzfLua zoxide" },
    { icon = "󱌣 ", key = "s", desc = "Session picker", action = ":AutoSession search" },
    { icon = "󱎸 ", key = "t", desc = "Find text", action = ":FzfLua live_grep" },
    {
      icon = " ",
      key = "c",
      desc = "Configuration",
      action = function()
        vim.cmd("cd " .. vim.fn.fnameescape(config_dir))
        vim.cmd "FzfLua files"
      end,
    },
    { icon = " ", key = "q", desc = "Quit Neovim", action = ":qa" },
  }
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
    width = 60,
    pane_gap = 4,
    preset = {
      header = NEOVIM_ASCII_HEADER,
      keys = dashboard_keys(),
    },
    sections = {
      dashboard_visual_header,
      { section = "keys", gap = 1, padding = 1 },
      dashboard_footer,
      dashboard_recent_files,
      { pane = 2, icon = " ", title = "Projects", section = "projects", limit = 6, indent = 2, padding = 1 },
      {
        pane = 2,
        icon = " ",
        title = "Git Status",
        section = "terminal",
        enabled = function()
          return vim.fn.executable "git" == 1 and Snacks.git.get_root() ~= nil
        end,
        cmd = "git --no-pager -c color.status=always status --short --branch --renames",
        height = 6,
        padding = 1,
        ttl = 5 * 60,
        indent = 2,
      },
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

  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("UserSnacksDashboardStats", { clear = true }),
    pattern = "LazyVimStarted",
    callback = function()
      if Snacks and Snacks.dashboard and Snacks.dashboard.update then
        pcall(Snacks.dashboard.update)
      end
    end,
  })
end

return M
