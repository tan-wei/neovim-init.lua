---@type LazyPluginSpec
local M = {
  "lukas-reineke/indent-blankline.nvim",
  dependencies = require("user.profile").is_full() and {
    "https://gitlab.com/HiPhish/rainbow-delimiters.nvim",
  } or {},
  event = { "BufReadPost", "BufNewFile" },
}

local INDENT_BLEND_ALPHA = 0.18
local SCOPE_BLEND_ALPHA = 0.72

M.init = function()
  vim.opt.list = true
  vim.opt.listchars:append "space:⋅"
  vim.opt.listchars:append "eol:↴"
end

M.config = function()
  local highlight = require "util.highlight"
  local rainbow = require "util.rainbow"

  local delimiter_groups = {}
  local scope_groups = {}
  local delimiter_to_scope_index = {}
  for i, slot in ipairs(rainbow.SLOTS) do
    delimiter_groups[i] = slot.delimiter
    scope_groups[i] = slot.scope
    delimiter_to_scope_index[slot.delimiter] = i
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
  local scope_lnum_ns = vim.api.nvim_create_namespace "user_ibl_scope_lnum"
  local INDENT_CHARS = { "|", "¦", "┆", "┊" }

  local function current_mode()
    local mode = vim.g.indent_scope_mode
    if mode == "both" or mode == "scope" or mode == "line_num" then
      return mode
    end
    return "both"
  end

  local function scope_config_for_mode(mode)
    if mode == "line_num" then
      -- Keep ibl's scope detector running to drive rainbow line numbers while
      -- rendering the scope column identically to muted background indent guides.
      return {
        enabled = true,
        show_start = false,
        show_end = false,
        highlight = "IblIndent",
        char = INDENT_CHARS,
      }
    end
    return {
      enabled = true,
      show_start = true,
      show_end = true,
      highlight = scope_groups,
      char = { "▏" },
    }
  end

  local function clear_scope_lnum(bufnr)
    if vim.api.nvim_buf_is_valid(bufnr) then
      vim.api.nvim_buf_clear_namespace(bufnr, scope_lnum_ns, 0, -1)
    end
  end

  local function clear_all_scope_lnum()
    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
      clear_scope_lnum(bufnr)
    end
  end

  local function render_scope_lnum(bufnr, scope, idx)
    if current_mode() ~= "line_num" or not vim.api.nvim_buf_is_valid(bufnr) then
      return
    end

    local line_count = vim.api.nvim_buf_line_count(bufnr)
    if line_count == 0 then
      return
    end

    local start_row, _, end_row = scope:range()
    local first_row = math.max(0, start_row)
    local last_row = math.min(line_count - 1, end_row)
    local skip_row = nil

    if vim.api.nvim_get_current_buf() == bufnr then
      local win = vim.api.nvim_get_current_win()
      -- Clamp extmarks to the visible window range so huge scopes stay O(screen height).
      first_row = math.max(first_row, vim.fn.line("w0", win) - 1)
      last_row = math.min(last_row, vim.fn.line("w$", win) - 1)

      if vim.wo[win].cursorline then
        local opt = vim.wo[win].cursorlineopt
        if opt == "both" or opt:find("number", 1, true) then
          -- Leave the active cursor line number to CursorLineNr (modicator.nvim).
          skip_row = vim.api.nvim_win_get_cursor(win)[1] - 1
        end
      end
    end

    local hl_group = scope_groups[((idx - 1) % #scope_groups) + 1]
    local extmark_opts = {
      number_hl_group = hl_group,
      priority = 10,
    }
    for row = first_row, last_row do
      if row ~= skip_row then
        vim.api.nvim_buf_set_extmark(bufnr, scope_lnum_ns, row, 0, extmark_opts)
      end
    end
  end

  -- Recreate harmonized highlights whenever the colorscheme changes.
  hooks.register(hooks.type.HIGHLIGHT_SETUP, function()
    local palette = rainbow.apply_delimiters()

    for i, slot in ipairs(rainbow.SLOTS) do
      local fg = palette.colors[i]
      -- Soften vertical scope guides into the background so they integrate
      -- seamlessly with the active colorscheme instead of competing with code.
      local scope_fg = palette.normal_bg and highlight.blend(fg, palette.normal_bg, SCOPE_BLEND_ALPHA) or fg
      vim.api.nvim_set_hl(0, slot.scope, { fg = scope_fg })
    end

    local indent_hl = resolve_indent_hl(palette.normal_fg, palette.normal_bg)
    local whitespace_hl = resolve_whitespace_hl(indent_hl)
    vim.api.nvim_set_hl(0, "IblIndent", indent_hl)
    vim.api.nvim_set_hl(0, "IblWhitespace", whitespace_hl)
  end)

  hooks.register(hooks.type.CLEAR, clear_scope_lnum)
  hooks.register(hooks.type.SCOPE_ACTIVE, function(bufnr)
    clear_scope_lnum(bufnr)
    return true
  end)
  hooks.register(hooks.type.SCOPE_HIGHLIGHT, function(tick, bufnr, scope, scope_index)
    local idx = match_scope_from_rainbow_extmark(tick, bufnr, scope, scope_index)
    render_scope_lnum(bufnr, scope, idx)
    return idx
  end)
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = vim.api.nvim_create_augroup("UserIblScopeLnum", { clear = true }),
    callback = function(ev)
      clear_scope_lnum(ev.buf)
    end,
  })

  vim.api.nvim_create_user_command("IndentScopeMode", function(ctx)
    local mode = ctx.args
    local has_hlchunk = package.loaded["hlchunk"] ~= nil
    if mode == "" or mode == "toggle" then
      local cur = current_mode()
      if has_hlchunk then
        mode = cur == "both" and "scope" or cur == "scope" and "line_num" or "both"
      else
        mode = cur == "scope" and "line_num" or "scope"
      end
    end
    if mode ~= "both" and mode ~= "scope" and mode ~= "line_num" then
      vim.notify(
        "indent_scope_mode: invalid mode '" .. mode .. "' (expected: both | scope | line_num | toggle)",
        vim.log.levels.ERROR,
        { title = "indent-blankline" }
      )
      return
    end

    if mode == "both" and not has_hlchunk then
      vim.notify(
        "hlchunk.nvim was not loaded at startup. Set `indent_scope_mode = 'both'` in lua/user/config.lua and restart.",
        vim.log.levels.WARN,
        { title = "indent-blankline" }
      )
      return
    end

    vim.g.indent_scope_mode = mode
    clear_all_scope_lnum()
    if has_hlchunk then
      local enable_hlchunk = mode == "both"
      pcall(vim.cmd, enable_hlchunk and "EnableHLChunk" or "DisableHLChunk")
      pcall(vim.cmd, enable_hlchunk and "EnableHLLineNum" or "DisableHLLineNum")
    end
    ibl.update { scope = scope_config_for_mode(mode) }

    vim.notify("indent_scope_mode -> " .. mode, vim.log.levels.INFO, { title = "indent-blankline" })
  end, {
    nargs = "?",
    complete = function()
      return { "both", "scope", "line_num", "toggle" }
    end,
    desc = "Switch indent scope mode: both (ibl scope + hlchunk) | scope (ibl scope only) | line_num (rainbow line_num only)",
  })

  vim.g.rainbow_delimiters = vim.tbl_deep_extend("force", vim.g.rainbow_delimiters or {}, {
    highlight = delimiter_groups,
  })

  ibl.setup {
    indent = {
      char = INDENT_CHARS,
      tab_char = { "»" },
      highlight = "IblIndent",
      smart_indent_cap = true,
      priority = 50,
    },
    scope = scope_config_for_mode(current_mode()),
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
        "snacks_dashboard",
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
