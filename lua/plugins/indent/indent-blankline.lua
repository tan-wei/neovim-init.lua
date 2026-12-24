---@type LazyPluginSpec
local M = {
  "lukas-reineke/indent-blankline.nvim",
  dependencies = {
    "https://gitlab.com/HiPhish/rainbow-delimiters.nvim",
  },
  event = { "BufReadPost", "BufNewFile" },
}

-- `rainbow-delimiters.nvim` injects these hardcoded Gruvbox hexes on every
-- ColorScheme event (`default = true`). Detect them so we do not mistake
-- plugin defaults for genuine colorscheme-defined RainbowDelimiter* groups.
local RAINBOW_PLUGIN_DEFAULTS = {
  RainbowDelimiterRed = 0xcc241d,
  RainbowDelimiterOrange = 0xd65d0e,
  RainbowDelimiterYellow = 0xd79921,
  RainbowDelimiterGreen = 0x689d6a,
  RainbowDelimiterCyan = 0xa89984,
  RainbowDelimiterBlue = 0x458588,
  RainbowDelimiterViolet = 0xb16286,
}

local RAINBOW_SLOTS = {
  {
    delimiter = "RainbowDelimiterRed",
    scope = "IblScopeRainbowRed",
    sources = { "@keyword.exception", "Exception", "PreProc", "Statement" },
    terminal = "terminal_color_1",
    fallback = 0xE06C75,
  },
  {
    delimiter = "RainbowDelimiterYellow",
    scope = "IblScopeRainbowYellow",
    sources = { "@type", "Type", "PreProc" },
    terminal = "terminal_color_3",
    fallback = 0xE5C07B,
  },
  {
    delimiter = "RainbowDelimiterBlue",
    scope = "IblScopeRainbowBlue",
    sources = { "@function", "Function", "Identifier" },
    terminal = "terminal_color_4",
    fallback = 0x61AFEF,
  },
  {
    delimiter = "RainbowDelimiterOrange",
    scope = "IblScopeRainbowOrange",
    sources = { "@number", "@constant", "Constant", "Number", "Boolean" },
    terminal = "terminal_color_9",
    fallback = 0xD19A66,
  },
  {
    delimiter = "RainbowDelimiterGreen",
    scope = "IblScopeRainbowGreen",
    sources = { "@string", "String", "Character" },
    terminal = "terminal_color_2",
    fallback = 0x98C379,
  },
  {
    delimiter = "RainbowDelimiterViolet",
    scope = "IblScopeRainbowViolet",
    sources = { "@keyword", "Keyword", "Statement", "Conditional" },
    terminal = "terminal_color_5",
    fallback = 0xC678DD,
  },
  {
    delimiter = "RainbowDelimiterCyan",
    scope = "IblScopeRainbowCyan",
    sources = { "Special", "@constructor", "@property", "Identifier", "Include" },
    terminal = "terminal_color_6",
    fallback = 0x56B6C2,
  },
}

local INDENT_BLEND_ALPHA = 0.18
local SCOPE_BLEND_ALPHA = 0.62

M.init = function()
  vim.opt.list = true
  vim.opt.listchars:append "space:⋅"
  vim.opt.listchars:append "eol:↴"
end

M.config = function()
  local highlight = require "util.highlight"

  local delimiter_groups = {}
  local scope_groups = {}
  local delimiter_to_scope_index = {}
  for i, slot in ipairs(RAINBOW_SLOTS) do
    delimiter_groups[i] = slot.delimiter
    scope_groups[i] = slot.scope
    delimiter_to_scope_index[slot.delimiter] = i
  end

  local function theme_defines_rainbow_delimiters()
    for _, slot in ipairs(RAINBOW_SLOTS) do
      local hl = highlight.get(slot.delimiter)
      if hl and hl.fg and hl.fg ~= RAINBOW_PLUGIN_DEFAULTS[slot.delimiter] then
        return true
      end
    end
    return false
  end

  local function resolve_theme_slot_fg(slot, normal_bg, use_native_rainbow)
    if vim.g.rainbow_delimiters_color_strategy == "fixed" then
      return slot.fallback
    end

    if use_native_rainbow then
      local native_fg = highlight.first({ slot.delimiter }, "fg", nil)
      if native_fg and native_fg ~= normal_bg then
        return native_fg
      end
    end

    for _, group in ipairs(slot.sources) do
      local fg = highlight.first({ group }, "fg", nil)
      if fg and fg ~= normal_bg then
        return fg
      end
    end

    local term_fg = highlight.parse_color(vim.g[slot.terminal])
    if term_fg and term_fg ~= normal_bg then
      return term_fg
    end

    return highlight.first({ "Normal" }, "fg", slot.fallback)
  end

  local function resolve_indent_hl(normal_fg, normal_bg)
    -- Respect colorschemes that explicitly define `IblIndent`.
    local native_indent = highlight.get "IblIndent"
    if native_indent and native_indent.fg then
      return native_indent
    end

    if normal_fg and normal_bg then
      return { fg = highlight.blend(normal_fg, normal_bg, INDENT_BLEND_ALPHA) }
    end

    return highlight.get "Whitespace" or highlight.get "NonText" or highlight.get "Comment" or { fg = 0x5C6370 }
  end

  local function resolve_whitespace_hl(indent_hl)
    local native_ws = highlight.get "IblWhitespace"
    if native_ws and (native_ws.fg or native_ws.bg) then
      return native_ws
    end

    return indent_hl
  end

  local function match_scope_from_rainbow_extmark(_, bufnr, scope, scope_index)
    local start_row, start_col = scope:start()
    local end_row, end_col = scope:end_()
    local start_line = vim.api.nvim_buf_get_lines(bufnr, start_row, start_row + 1, false)[1]
    local end_line = vim.api.nvim_buf_get_lines(bufnr, end_row, end_row + 1, false)[1]

    local function inspect_pos(pos)
      if pos[1] < 0 or pos[2] < 0 then
        return {}
      end
      return vim.api.nvim_buf_get_extmarks(bufnr, -1, pos, pos, {
        type = "highlight",
        details = true,
      })
    end

    local candidates = {}
    if end_line then
      table.insert(candidates, inspect_pos { end_row, end_col - 1 })
    end
    if start_line then
      table.insert(candidates, inspect_pos { start_row, start_col })
    end
    if end_line then
      table.insert(candidates, inspect_pos { end_row, (end_line:find "%S" or 1) - 1 })
    end
    if start_line then
      table.insert(candidates, inspect_pos { start_row, #start_line - 1 })
    end

    for _, extmarks in ipairs(candidates) do
      for _, extmark in ipairs(extmarks) do
        local idx = delimiter_to_scope_index[extmark[4].hl_group]
        if idx ~= nil then
          return idx
        end
      end
    end

    return scope_index
  end

  local ibl = require "ibl"
  local hooks = require "ibl.hooks"

  -- Recreate harmonized highlights whenever the colorscheme changes.
  hooks.register(hooks.type.HIGHLIGHT_SETUP, function()
    local normal_hl = highlight.get "Normal" or {}
    local normal_fg = normal_hl.fg
    local normal_bg = normal_hl.bg
    local use_native_rainbow = theme_defines_rainbow_delimiters()

    for _, slot in ipairs(RAINBOW_SLOTS) do
      local fg = resolve_theme_slot_fg(slot, normal_bg, use_native_rainbow)
      -- Keep brackets crisp with the active colorscheme's native hues.
      vim.api.nvim_set_hl(0, slot.delimiter, { fg = fg })

      -- Soften vertical scope guides into the background so they integrate
      -- seamlessly with the active colorscheme instead of competing with code.
      local scope_fg = normal_bg and highlight.blend(fg, normal_bg, SCOPE_BLEND_ALPHA) or fg
      vim.api.nvim_set_hl(0, slot.scope, { fg = scope_fg })
    end

    local indent_hl = resolve_indent_hl(normal_fg, normal_bg)
    local whitespace_hl = resolve_whitespace_hl(indent_hl)
    vim.api.nvim_set_hl(0, "IblIndent", indent_hl)
    vim.api.nvim_set_hl(0, "IblWhitespace", whitespace_hl)
  end)

  hooks.register(hooks.type.SCOPE_HIGHLIGHT, match_scope_from_rainbow_extmark)
  vim.g.rainbow_delimiters = vim.tbl_deep_extend("force", vim.g.rainbow_delimiters or {}, {
    highlight = delimiter_groups,
  })

  ibl.setup {
    indent = {
      char = { "|", "¦", "┆", "┊" },
      tab_char = { "»" },
      highlight = "IblIndent",
      smart_indent_cap = true,
      priority = 50,
    },
    scope = {
      show_start = true,
      show_end = true,
      highlight = scope_groups,
      char = { "▏" },
    },
    whitespace = {
      highlight = "IblWhitespace",
      remove_blankline_trail = true,
    },
    exclude = {
      filetypes = {
        "",
        "NeogitCommitMessage",
        "NeogitConsole",
        "NeogitLogView",
        "NeogitPopup",
        "NeogitStatus",
        "NvimTree",
        "Outline",
        "Trouble",
        "alpha",
        "dap-repl",
        "dapui_breakpoints",
        "dapui_console",
        "dapui_hover",
        "dapui_scopes",
        "dapui_stacks",
        "dapui_watches",
        "dashboard",
        "dbui",
        "floaterm",
        "flutterToolsOutline",
        "fugitive",
        "fugitiveblame",
        "fzf",
        "fzflua_backdrop",
        "git",
        "gitcommit",
        "gitrebase",
        "help",
        "lazy",
        "log",
        "lspinfo",
        "mason",
        "org",
        "orgagenda",
        "packer",
        "startify",
        "term",
        "undotree",
        "vista",
      },
      buftypes = { "terminal", "nofile" },
    },
  }
end

return M
