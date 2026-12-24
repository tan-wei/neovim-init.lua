---@type LazyPluginSpec
local M = {
  "nvim-lualine/lualine.nvim",
  dependencies = {
    "folke/noice.nvim",
    "nvim-tree/nvim-web-devicons",
    "meuter/lualine-so-fancy.nvim",
    "abccsss/nvim-gitstatus",
    "bwpge/lualine-pretty-path",
  },
  event = "VeryLazy",
}

M.config = function()
  local lualine = require "lualine"
  local lualine_highlight = require "lualine.highlight"
  local devicons = require "nvim-web-devicons"
  local has_noice, noice = pcall(require, "noice")
  local indent_icon = devicons.get_icon_by_filetype("editorconfig", { default = true }) or "↹"
  local jj_status = require "util.jj_status"
  jj_status.setup()

  local wider_than = function(width)
    local available = vim.o.laststatus == 3 and vim.o.columns or vim.fn.winwidth(0)
    return available > width
  end

  local hide_in_width = function()
    return wider_than(80)
  end

  -- UTF-8 safe truncation (counts characters, not bytes).
  local function truncate(text, max_len)
    if vim.fn.strchars(text) > max_len then
      return vim.fn.strcharpart(text, 0, max_len - 1) .. "…"
    end

    return text
  end

  -- Memoize a statusline helper within the current synchronous redraw tick
  -- (per buffer) so cond / status / color share one computation without ever
  -- serving stale state on subsequent frames.
  local function memo_per_tick(fn)
    local cache = {}
    local scheduled = false

    return function()
      local key = vim.api.nvim_get_current_buf()
      local entry = cache[key]
      if entry ~= nil then
        return entry.value
      end

      local value = fn()
      cache[key] = { value = value }
      if not scheduled then
        scheduled = true
        vim.schedule(function()
          cache = {}
          scheduled = false
        end)
      end

      return value
    end
  end

  -- Highlight cache invalidated on ColorScheme / background changes.
  local hl_cache = {
    theme_key = "",
    bg = {},
    edge = {},
    csv_fg = {},
    csv_num_groups = nil,
  }

  local function current_theme_key()
    return (vim.g.colors_name or "") .. ":" .. vim.o.background
  end

  local function reset_hl_cache()
    hl_cache.theme_key = current_theme_key()
    hl_cache.bg = {}
    hl_cache.edge = {}
    hl_cache.csv_fg = {}
    hl_cache.csv_num_groups = nil
  end

  local function ensure_hl_cache_fresh()
    if hl_cache.theme_key ~= current_theme_key() then
      reset_hl_cache()
    end
  end

  local function format_hl_color(value)
    if type(value) == "string" then
      return value
    end
    if type(value) == "number" then
      return string.format("#%06x", value)
    end
    return nil
  end

  local function rendered_background(group)
    ensure_hl_cache_fresh()
    local cached = hl_cache.bg[group]
    if cached ~= nil then
      return cached or nil
    end

    local hl = lualine_highlight.get_lualine_hl(group)
    if type(hl) ~= "table" then
      hl = vim.api.nvim_get_hl(0, { name = group, link = false })
    end

    local bg = nil
    if type(hl) == "table" then
      bg = format_hl_color(hl.reverse and (hl.fg or hl.bg) or hl.bg)
    end

    hl_cache.bg[group] = bg or false
    return bg
  end

  -- True when the nvim-tree sidebar is currently visible; the cwd is then
  -- already displayed in the bufferline offset, so we hide it from the statusline.
  local function tree_visible()
    if require("util.package").is_loaded "nvim-tree.lua" then
      local ok, api = pcall(require, "nvim-tree.api")
      if ok then
        return api.tree.is_visible()
      end
    end

    return false
  end

  local cwd = {
    "fancy_cwd",
    cond = function()
      return not tree_visible()
    end,
  }

  local function badge(component, color)
    local fmt = component.fmt

    local function highlight_name(stl_hl)
      if type(stl_hl) ~= "string" then
        return nil
      end

      return stl_hl:match "^%%#(.-)#$"
    end

    return vim.tbl_extend("force", {
      padding = 0,
      color = color or "PmenuSel",
      fmt = function(str, self)
        if fmt then
          str = fmt(str, self)
        end

        if str == nil or str == "" then
          return ""
        end

        local button_hl = self:get_default_hl()
        local section_hl = self.default_hl or lualine_highlight.format_highlight(self.options.self.section)
        local button_group = highlight_name(button_hl)
        local section_group = highlight_name(section_hl)

        if not button_group or not section_group then
          return str
        end

        local button_bg = rendered_background(button_group)
        local section_bg = rendered_background(section_group)

        if not button_bg or not section_bg or button_bg == section_bg then
          return str
        end

        local edge_hl_name = table.concat({
          "lualine_badge_edge",
          self.options.component_name,
          tostring(button_bg):gsub("#", ""),
          tostring(section_bg):gsub("#", ""),
        }, "_")
        local edge_hl = hl_cache.edge[edge_hl_name]
        if not edge_hl or not lualine_highlight.highlight_exists(edge_hl_name) then
          lualine_highlight.highlight(edge_hl_name, button_bg, section_bg, nil, nil)
          edge_hl = "%#" .. edge_hl_name .. "#"
          hl_cache.edge[edge_hl_name] = edge_hl
        end

        return table.concat {
          edge_hl,
          "",
          button_hl,
          " ",
          str,
          " ",
          edge_hl,
          "",
        }
      end,
    }, component)
  end

  local function compact_jj(text, width)
    text = text:gsub("%c", " ")
    if vim.fn.strdisplaywidth(text) > width then
      local length = vim.fn.strchars(text)
      while length > 0 and vim.fn.strdisplaywidth(vim.fn.strcharpart(text, 0, length)) > width - 3 do
        length = length - 1
      end
      text = vim.fn.strcharpart(text, 0, length) .. "..."
    end
    return text:gsub("%%", "%%%%")
  end

  local jj = badge {
    function()
      local state = jj_status.get()
      if not state then
        return ""
      end
      local text = "JJ " .. (state.change_id or (state.error and "?" or "..."))
      if not state.change_id then
        return text
      end
      if state.conflict then
        text = text .. "  conflict"
      elseif state.empty then
        text = text .. " ∅"
      else
        text = text .. " *"
      end
      if state.divergent then
        text = text .. " divergent"
      end
      if wider_than(100) and state.bookmarks and state.bookmarks ~= "" then
        text = text .. "  " .. compact_jj(state.bookmarks, wider_than(150) and 24 or 14)
      end
      if wider_than(150) and state.description and state.description ~= "" then
        text = text .. " · " .. compact_jj(state.description, 28)
      end
      return text
    end,
    color = function()
      local state = jj_status.get()
      return state and (state.conflict or state.error or state.divergent) and "DiagnosticError" or "PmenuSel"
    end,
    on_click = function(_, mouse_button)
      if mouse_button == "l" then
        vim.schedule(function()
          local state = jj_status.get()
          if state then
            require("jj.cmd").j { "--repository", state.root, "status" }
          end
        end)
      end
    end,
  }

  local function git_only()
    return jj_status.get() == nil
  end

  local diagnostics = {
    "diagnostics",
    sources = { "nvim_diagnostic" },
    sections = { "error", "warn" },
    symbols = { error = " ", warn = " " },
    colored = false,
    update_in_insert = false,
    always_visible = true,
  }

  local diff = {
    "diff",
    colored = false,
    symbols = { added = " ", modified = " ", removed = " " }, -- changes diff symbols
    cond = hide_in_width,
    source = function()
      local git_status = vim.b.gitsigns_status_dict
      if git_status == nil then
        return
      end

      local modify_num = git_status.changed
      local remove_num = git_status.removed
      local add_num = git_status.added

      local info = { added = add_num, modified = modify_num, removed = remove_num }
      return info
    end,
  }

  local mode = {
    "mode",
    fmt = function(str)
      return "-- " .. str .. " --"
    end,
  }

  local filetype = {
    "filetype",
    colored = true,
    icon_only = false,
    icon = nil,
  }

  local branch = {
    "branch",
    icons_enabled = true,
    icon = "",
  }

  local location = {
    "location",
    padding = 0,
  }

  -- cool function for progress
  local progress = function()
    local current_line = vim.fn.line "."
    local total_lines = vim.fn.line "$"
    local chars = { "__", "▁▁", "▂▂", "▃▃", "▄▄", "▅▅", "▆▆", "▇▇", "██" }
    local line_ratio = current_line / total_lines
    local index = math.ceil(line_ratio * #chars)
    return chars[index]
  end

  local spaces = {
    function()
      return indent_icon .. " " .. vim.bo[0].shiftwidth
    end,
    cond = function()
      return wider_than(110)
    end,
  }

  local session = {
    function()
      local auto_session_lib = require "auto-session.lib"
      local session_name = auto_session_lib.current_session_name(true)

      if session_name == "" then
        return ""
      end

      if not wider_than(105) then
        return "󱂬"
      end

      if wider_than(160) then
        return "󱂬 " .. session_name
      end

      return "󱂬 " .. truncate(session_name, 18)
    end,
  }

  local is_windows = require("util.os").is_windows()

  local function make_relative_path(path, root)
    if not root or root == "" or path:match "^%a+://" then
      return path
    end
    local normalized_path = vim.fs.normalize(path)
    local normalized_root = vim.fs.normalize(root)
    local relative = vim.fs.relpath(normalized_root, normalized_path) or normalized_path
    if is_windows then
      relative = relative:gsub("/", "\\")
    end
    return relative
  end

  local get_harpoon_state = memo_per_tick(function()
    if not package.loaded["harpoon"] then
      return nil
    end
    local ok, harpoon = pcall(require, "harpoon")
    if not ok then
      return nil
    end

    local list = harpoon:list()
    local length = list:length()
    if length == 0 then
      return {
        harpoon = harpoon,
        list = list,
        length = 0,
        index = nil,
      }
    end

    local name = vim.api.nvim_buf_get_name(0)
    if name == "" then
      return {
        harpoon = harpoon,
        list = list,
        length = length,
        index = nil,
      }
    end

    local root = list.config.get_root_dir()
    local relative = make_relative_path(name, root)
    local _, index = list:get_by_value(relative)

    return {
      harpoon = harpoon,
      list = list,
      length = length,
      index = index,
    }
  end)

  local get_multicursor_state = memo_per_tick(function()
    if not package.loaded["multicursor-nvim"] then
      return nil
    end
    local ok, mc = pcall(require, "multicursor-nvim")
    if not ok or not mc.hasCursors() then
      return nil
    end

    return {
      total = mc.numCursors(),
      disabled = mc.numDisabledCursors(),
    }
  end)

  local harpoon_status = badge {
    function()
      local state = get_harpoon_state()
      if state == nil or state.length == 0 then
        return ""
      end

      if state.index then
        return string.format("󰀱 %d/%d", state.index, state.length)
      end

      if wider_than(110) then
        return string.format("󰀱 -/%d", state.length)
      end

      return string.format("󰀱 %d", state.length)
    end,
    cond = function()
      local state = get_harpoon_state()
      return state ~= nil and state.length > 0
    end,
    color = function()
      local state = get_harpoon_state()
      if state and state.index then
        return "PmenuSel"
      end

      return "StatusLine"
    end,
    on_click = function(_, mouse_button)
      if mouse_button ~= "l" then
        return
      end

      local state = get_harpoon_state()
      if state == nil then
        return
      end

      vim.schedule(function()
        state.harpoon.ui:toggle_quick_menu(state.list)
      end)
    end,
  }

  local multicursor_status = badge {
    function()
      local state = get_multicursor_state()
      if state == nil then
        return ""
      end

      local parts = { string.format("󰆿 %d", state.total) }
      if state.disabled > 0 then
        parts[#parts + 1] = string.format("󰎀 %d", state.disabled)
      end

      return table.concat(parts, " ")
    end,
    cond = function()
      return get_multicursor_state() ~= nil
    end,
    color = function()
      local state = get_multicursor_state()
      if state and state.disabled > 0 then
        return "Search"
      end

      return "PmenuSel"
    end,
  }

  local colorscheme = badge({
    function()
      local scheme = vim.g.colors_name or "none"

      if not wider_than(105) then
        return ""
      end

      if wider_than(155) then
        return " " .. scheme
      end

      return " " .. truncate(scheme, 14)
    end,
    on_click = function(_, mouse_button)
      if mouse_button ~= "l" then
        return
      end

      vim.schedule(function()
        local ok, randomizer = pcall(require, "colorscheme-randomizer")
        if not ok then
          return
        end

        randomizer.randomize()
        pcall(function()
          require("lualine").refresh { place = { "statusline" } }
        end)
      end)
    end,
  }, "PmenuSel")

  local function truncate_left(text, max_len)
    local len = vim.fn.strchars(text)
    if len > max_len then
      return "…" .. vim.fn.strcharpart(text, len - (max_len - 1), max_len - 1)
    end

    return text
  end

  local function format_project_config_label(filename)
    if type(filename) ~= "string" or filename == "" then
      return nil
    end

    local normalized = vim.fs.normalize(filename)
    local cwd = vim.fs.normalize(vim.uv.cwd() or "")
    if cwd ~= "" then
      local rel = vim.fs.relpath(cwd, normalized)
      if rel and rel ~= "" then
        return rel
      end

      local tail = vim.fs.basename(normalized)
      local parent = vim.fs.dirname(normalized)
      local config_dir = parent
      if parent and vim.fs.basename(parent) == ".nvim" then
        tail = ".nvim/" .. tail
        config_dir = vim.fs.dirname(parent)
      end

      if config_dir and config_dir ~= "" then
        local cwd_rel = vim.fs.relpath(config_dir, cwd)
        if cwd_rel and cwd_rel ~= "" and cwd_rel ~= "." then
          local depth = #vim.split(cwd_rel, "/", { plain = true, trimempty = true })
          if depth > 0 and depth <= 3 then
            return string.rep("../", depth) .. tail
          end
        end
      end
    end

    return vim.fn.fnamemodify(normalized, ":~:."):gsub("\\", "/")
  end

  local project_config = badge({
    function()
      if not wider_than(115) then
        return ""
      end

      local label = format_project_config_label(vim.g.project_config_local_file)
      if not label or label == "" then
        return ""
      end

      if wider_than(160) then
        return " " .. label
      end

      return " " .. truncate_left(label, 18)
    end,
    cond = function()
      return vim.g.project_config_local_active == true
    end,
    on_click = function(_, mouse_button)
      if mouse_button ~= "l" then
        return
      end

      local filename = vim.g.project_config_local_file
      if type(filename) ~= "string" or filename == "" then
        return
      end

      vim.schedule(function()
        vim.cmd("edit " .. vim.fn.fnameescape(filename))
      end)
    end,
  }, "PmenuSel")

  local get_ecolog_env_file = memo_per_tick(function()
    if not package.loaded["ecolog"] then
      return nil
    end

    local ok, ecolog = pcall(require, "ecolog")
    if not ok or type(ecolog.statusline) ~= "function" then
      return nil
    end

    local ok_sl, sl = pcall(ecolog.statusline)
    if not ok_sl or type(sl) ~= "table" or not sl.is_running() then
      return nil
    end

    return sl.get_active_file()
  end)

  local ecolog_env = badge {
    function()
      local active_file = get_ecolog_env_file()
      if not active_file then
        return ""
      end

      if not wider_than(115) then
        return "󰌾"
      end

      if wider_than(160) then
        return "󰌾 " .. active_file
      end

      return "󰌾 " .. truncate(active_file, 14)
    end,
    cond = function()
      return get_ecolog_env_file() ~= nil
    end,
    color = function()
      return rendered_background "DiffAdd" and "DiffAdd" or "Search"
    end,
    on_click = function(_, mouse_button)
      if mouse_button == "l" then
        vim.schedule(function()
          vim.cmd "Ecolog list"
        end)
      elseif mouse_button == "r" then
        vim.schedule(function()
          vim.cmd "Ecolog files select"
        end)
      elseif mouse_button == "m" then
        vim.schedule(function()
          vim.cmd "Ecolog files open_active"
        end)
      end
    end,
  }

  local encoding = {
    function()
      return "󰈙 " .. vim.opt.fileencoding:get()
    end,
    cond = function()
      return wider_than(130)
    end,
  }

  local blame = {
    function()
      if not package.loaded["gitblame"] then
        return ""
      end
      local ok, git_blame = pcall(require, "gitblame")
      if not ok then
        return ""
      end

      return " " .. git_blame.get_current_blame_text()
    end,
    cond = function()
      if not git_only() or not package.loaded["gitblame"] then
        return false
      end
      local ok, git_blame = pcall(require, "gitblame")
      if not ok then
        return false
      end

      return git_blame.is_blame_text_available()
    end,
  }

  local function compact_recorder_recording_status()
    local reg = vim.fn.reg_recording()
    if reg == "" then
      return ""
    end

    if wider_than(120) then
      return " [" .. reg .. "]"
    end

    return " " .. reg
  end

  local get_current_linters = memo_per_tick(function()
    if not package.loaded["lint"] then
      return {}
    end
    local ok, lint = pcall(require, "lint")
    if not ok or type(lint.linters_by_ft) ~= "table" then
      return {}
    end

    local filetype = vim.bo[0].filetype
    if filetype == "" then
      return {}
    end

    local linters = {}
    local seen = {}

    local function add_linters(ft)
      if ft == nil or ft == "" then
        return
      end

      local configured = lint.linters_by_ft[ft]
      if type(configured) ~= "table" then
        return
      end

      for _, name in ipairs(configured) do
        if not seen[name] then
          seen[name] = true
          table.insert(linters, name)
        end
      end
    end

    add_linters "_"
    add_linters "*"
    add_linters(filetype)

    for _, ft in ipairs(vim.split(filetype, ".", { plain = true, trimempty = true })) do
      add_linters(ft)
    end

    table.sort(linters)

    return linters
  end)

  local linter_status = {
    icon = "",
    function()
      local linters = get_current_linters()
      if #linters == 0 then
        return ""
      end

      local max_len = wider_than(160) and 30 or wider_than(120) and 18 or 12
      return truncate(table.concat(linters, ","), max_len)
    end,
    cond = function()
      return #get_current_linters() > 0
    end,
  }

  local noice_components_x = {}

  if has_noice then
    noice_components_x = {
      {
        noice.api.status.command.get,
        cond = noice.api.status.command.has,
        color = { fg = "#ff9e64" },
      },
      {
        noice.api.status.mode.get,
        cond = noice.api.status.mode.has,
        color = { fg = "#ff9e64" },
      },
    }
  end

  local macro_components_c = {
    {
      function()
        local recorder = package.loaded["recorder"]
        if type(recorder) == "table" and type(recorder.displaySlots) == "function" then
          return recorder.displaySlots()
        end
        return ""
      end,
      cond = function()
        return package.loaded["recorder"] ~= nil
      end,
    },
  }
  local macro_components_z = {
    {
      function()
        return compact_recorder_recording_status()
      end,
    },
  }

  local function resolve_csv_delimiter(delim)
    if delim == "\\t" then
      return "\t", true
    end
    if type(delim) == "string" and #delim == 1 then
      return delim, true
    end
    return delim, false
  end

  local function split_csv_line(line, delim)
    local sep, is_plain = resolve_csv_delimiter(delim)
    if is_plain then
      return vim.split(line, sep, { plain = true }), #sep
    end
    return vim.fn.split(line, delim, true), #delim
  end

  local get_csv_column_state = memo_per_tick(function()
    local delim = vim.b.csv_delimiter
    if delim == nil then
      return nil
    end

    local line = vim.api.nvim_get_current_line()
    if line == "" then
      return nil
    end

    local fields, sep_len = split_csv_line(line, delim)
    local cur_col = vim.fn.col "."
    local col_idx = 0
    local pos = 0
    for i, f in ipairs(fields) do
      pos = pos + #f
      if cur_col <= pos then
        col_idx = i - 1
        break
      end
      pos = pos + sep_len
    end
    if cur_col > pos then
      col_idx = #fields - 1
    end

    -- Grab the first non-empty line as the header.
    local header_line = line
    local total_lines = vim.api.nvim_buf_line_count(0)
    local first_lines = vim.api.nvim_buf_get_lines(0, 0, math.min(total_lines, 20), false)
    for _, l in ipairs(first_lines) do
      if l ~= "" then
        header_line = l
        break
      end
    end

    local header = split_csv_line(header_line, delim)
    local col_name = nil
    if col_idx >= 0 and col_idx < #header then
      col_name = truncate(header[col_idx + 1], 40)
    end

    return {
      col_idx = col_idx,
      col_name = col_name,
    }
  end)

  local function get_csv_col_color(col_idx)
    ensure_hl_cache_fresh()
    if hl_cache.csv_num_groups == nil then
      local num_groups = 0
      while vim.fn.hlexists("csvCol" .. num_groups) == 1 do
        num_groups = num_groups + 1
      end
      hl_cache.csv_num_groups = num_groups
    end

    local num_groups = hl_cache.csv_num_groups
    if num_groups == 0 then
      return nil
    end

    local group_idx = col_idx % num_groups
    local cached = hl_cache.csv_fg[group_idx]
    if cached ~= nil then
      return cached or nil
    end

    local group = "csvCol" .. group_idx
    local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
    local resolved = nil
    if type(hl) == "table" and hl.fg then
      resolved = { fg = string.format("#%06x", hl.fg) }
    elseif vim.fn.hlexists(group) == 1 then
      resolved = group
    end

    hl_cache.csv_fg[group_idx] = resolved or false
    return resolved
  end

  local csv_status = {
    function()
      local ok, state = pcall(get_csv_column_state)
      if ok and state and state.col_name and state.col_name ~= "" then
        return string.format(" %s", state.col_name)
      end
      return ""
    end,
    cond = function()
      -- b:csv_delimiter is set by Neovim's built-in syntax/csv.vim and syntax/tsv.vim.
      return vim.b.csv_delimiter ~= nil
    end,
    color = function()
      local ok, result = pcall(function()
        local state = get_csv_column_state()
        if not state then
          return nil
        end
        return get_csv_col_color(state.col_idx)
      end)

      if ok and result then
        return result
      end
      return { fg = "green" }
    end,
  }

  local config = {
    options = {
      icons_enabled = true,
      theme = "auto",
      component_separators = { left = "", right = "" },
      section_separators = { left = "", right = "" },
      disabled_filetypes = { "alpha", "dashboard", "NvimTree", "Outline", "grug-far", "oil" },
      always_divide_middle = true,
    },
    sections = {
      lualine_a = {
        jj,
        {
          "gitstatus",
          cond = git_only,
          icon = { "", color = { fg = "#fc5603" } },
          sections = {
            { "branch", format = "{}" },
            { "is_dirty", format = "*" },
            { "up_to_date_and_clean", format = "✓" },
          },
          sep = "",
        },
        {
          "gitstatus",
          cond = git_only,
          sections = {
            { "ahead", format = "{}↑" },
            { "behind", format = "{}↓" },
            { "conflicted", format = "{}!" },
            { "staged", format = "{}=" },
            { "untracked", format = "{}+" },
            { "modified", format = "{}*" },
            { "renamed", format = "{}~" },
            { "deleted", format = "{}-" },
            { "stashed", format = "{}$" },
          },
        },
        "fancy_diagnostics",
      },
      lualine_b = { { "fancy_mode", width = 8 } },
      lualine_c = vim.list_extend(
        { cwd, project_config, ecolog_env, session, colorscheme, harpoon_status, multicursor_status },
        macro_components_c
      ),
      lualine_x = vim.list_extend(
        noice_components_x,
        { csv_status, "overseer", blame, "fancy_searchcount", spaces, encoding, "fancy_filetype" }
      ),
      lualine_y = { "fancy_location", progress },
      lualine_z = vim.list_extend(macro_components_z, { "fancy_lsp_servers", linter_status }),
    },
    inactive_sections = {
      lualine_a = {},
      lualine_b = {},
      lualine_c = { { "pretty_path", icon_show = true } },
      lualine_x = { "fancy_location" },
      lualine_y = {},
      lualine_z = {},
    },
    tabline = {},
    extensions = {
      "aerial",
      "fugitive",
      "fzf",
      "lazy",
      "man",
      "mason",
      "mundo",
      "nvim-dap-ui",
      "nvim-tree",
      "overseer",
      "quickfix",
      "symbols-outline",
      "toggleterm",
      "trouble",
    },
  }

  -- Inserts a component in lualine_c at left section
  local function ins_left(component)
    table.insert(config.sections.lualine_c, component)
  end

  -- Inserts a component in lualine_x ot right section
  local function ins_right(component)
    table.insert(config.sections.lualine_x, component)
  end

  local lsp_progress_spinner = { "🌑 ", "🌒 ", "🌓 ", "🌔 ", "🌕 ", "🌖 ", "🌗 ", "🌘 " }
  local lsp_progress_state = {}
  local lsp_progress_frame = 1
  local lsp_progress_timer = nil
  local lsp_progress_refresh_scheduled = false

  local function schedule_lsp_progress_refresh()
    if lsp_progress_refresh_scheduled then
      return
    end
    lsp_progress_refresh_scheduled = true
    vim.schedule(function()
      lsp_progress_refresh_scheduled = false
      pcall(lualine.refresh, { place = { "statusline" } })
    end)
  end

  local function has_active_lsp_progress()
    for _, entry in pairs(lsp_progress_state) do
      for _, item in pairs(entry.tokens) do
        if not item.done then
          return true
        end
      end
    end
    return false
  end

  local function sync_lsp_progress_timer()
    if has_active_lsp_progress() then
      if not lsp_progress_timer then
        lsp_progress_timer = vim.uv.new_timer()
        if lsp_progress_timer then
          lsp_progress_timer:start(125, 125, function()
            lsp_progress_frame = (lsp_progress_frame % #lsp_progress_spinner) + 1
            schedule_lsp_progress_refresh()
          end)
        end
      end
    elseif lsp_progress_timer then
      lsp_progress_timer:stop()
      lsp_progress_timer:close()
      lsp_progress_timer = nil
    end
  end

  -- Drive LSP progress from Neovim's native `LspProgress` event instead of
  -- overriding `vim.lsp.handlers["$/progress"]` (also receives custom progress
  -- emitted by `util.workspace_diagnostics`).
  local lsp_progress_group = vim.api.nvim_create_augroup("user-lualine-lsp-progress", { clear = true })
  vim.api.nvim_create_autocmd("LspProgress", {
    group = lsp_progress_group,
    callback = function(args)
      local data = args.data
      if type(data) ~= "table" then
        return
      end

      local client_id = data.client_id
      local params = data.params
      local value = type(params) == "table" and params.value or nil
      if not client_id or type(value) ~= "table" then
        return
      end

      local client = vim.lsp.get_client_by_id(client_id)
      local entry = lsp_progress_state[client_id]
      if not entry then
        entry = {
          name = client and client.name or tostring(client_id),
          tokens = {},
        }
        lsp_progress_state[client_id] = entry
      elseif client and client.name then
        entry.name = client.name
      end

      local token_key = tostring(params.token)
      local item = entry.tokens[token_key] or {}
      entry.tokens[token_key] = item

      local kind = value.kind
      if value.title and value.title ~= "" then
        item.title = value.title
      end
      if value.message ~= nil then
        item.message = value.message
      end
      if value.percentage ~= nil then
        item.percentage = value.percentage
      end

      if kind == "end" then
        item.done = true
        if item.percentage ~= nil then
          item.percentage = 100
        end
        item.message = (value.message and value.message ~= "") and value.message or "Completed"
        local done_seq = (item.seq or 0) + 1
        item.seq = done_seq
        vim.defer_fn(function()
          local cur_entry = lsp_progress_state[client_id]
          local cur_item = cur_entry and cur_entry.tokens[token_key]
          if cur_item and cur_item.done and cur_item.seq == done_seq then
            cur_entry.tokens[token_key] = nil
            if next(cur_entry.tokens) == nil then
              lsp_progress_state[client_id] = nil
            end
            sync_lsp_progress_timer()
            schedule_lsp_progress_refresh()
          end
        end, 500)
      else
        item.done = false
        item.seq = (item.seq or 0) + 1
      end

      sync_lsp_progress_timer()
      schedule_lsp_progress_refresh()
    end,
  })

  vim.api.nvim_create_autocmd("LspDetach", {
    group = lsp_progress_group,
    callback = function(args)
      local client_id = args.data and args.data.client_id
      if not client_id then
        return
      end
      local client = vim.lsp.get_client_by_id(client_id)
      if not client or client:is_stopped() then
        lsp_progress_state[client_id] = nil
        sync_lsp_progress_timer()
        schedule_lsp_progress_refresh()
      end
    end,
  })

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = lsp_progress_group,
    callback = function()
      if lsp_progress_timer then
        lsp_progress_timer:stop()
        lsp_progress_timer:close()
        lsp_progress_timer = nil
      end
    end,
  })

  local function format_lsp_progress_item(item, wide)
    local parts = {}
    if item.title and item.title ~= "" then
      table.insert(
        parts,
        item.title .. (wide and (item.percentage ~= nil or (item.message and item.message ~= "")) and ": " or "")
      )
    end
    if item.percentage ~= nil then
      table.insert(parts, string.format("%d%%", item.percentage))
    end
    if wide and item.message and item.message ~= "" then
      local msg = item.message:gsub("%c", " ")
      table.insert(parts, "(" .. msg .. ")")
    end
    return table.concat(parts, " "):gsub(":  ", ": ")
  end

  local lsp_progress = {
    function()
      if next(lsp_progress_state) == nil then
        return ""
      end

      local client_ids = {}
      for client_id in pairs(lsp_progress_state) do
        if vim.lsp.get_client_by_id(client_id) then
          table.insert(client_ids, client_id)
        else
          lsp_progress_state[client_id] = nil
        end
      end
      if #client_ids == 0 then
        sync_lsp_progress_timer()
        return ""
      end
      table.sort(client_ids)

      local wide = wider_than(150)
      local medium = wider_than(110)
      local spinner = lsp_progress_spinner[lsp_progress_frame]
      local client_chunks = {}

      for _, client_id in ipairs(client_ids) do
        local entry = lsp_progress_state[client_id]
        local token_keys = vim.tbl_keys(entry.tokens)
        table.sort(token_keys)

        local details = {}
        local pct_only = nil
        for _, key in ipairs(token_keys) do
          local item = entry.tokens[key]
          if pct_only == nil and item.percentage ~= nil then
            pct_only = item.percentage
          end
          if medium then
            local formatted = format_lsp_progress_item(item, wide)
            if formatted ~= "" then
              table.insert(details, formatted)
            end
          end
        end

        local chunk = "[" .. entry.name .. "] " .. spinner
        if medium and #details > 0 then
          local detail_text = truncate(table.concat(details, " | "), wide and 64 or 32)
          chunk = chunk .. detail_text
        elseif pct_only ~= nil then
          chunk = chunk .. string.format("%d%%", pct_only)
        end

        table.insert(client_chunks, chunk)
      end

      return table.concat(client_chunks, " "):gsub("%%", "%%%%")
    end,
    cond = function()
      return next(lsp_progress_state) ~= nil
    end,
  }

  ins_left(lsp_progress)

  ins_left(function()
    if not package.loaded["lint"] then
      return ""
    end
    local ok, lint = pcall(require, "lint")
    if not ok then
      return ""
    end

    local running = lint.get_running()
    if #running == 0 then
      return ""
    end

    return " " .. truncate(table.concat(running, ","), 30)
  end)

  local hl_cache_group = vim.api.nvim_create_augroup("user-lualine-hl-cache", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = hl_cache_group,
    callback = reset_hl_cache,
  })
  vim.api.nvim_create_autocmd("OptionSet", {
    group = hl_cache_group,
    pattern = "background",
    callback = reset_hl_cache,
  })

  lualine.setup(config)
end

return M
