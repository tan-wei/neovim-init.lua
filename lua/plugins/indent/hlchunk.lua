---@type LazyPluginSpec
local M = {
  "shellRaining/hlchunk.nvim",
  cond = function()
    return vim.g.indent_scope_mode == "ibl_hlchunk"
  end,
  dependencies = {
    "lukas-reineke/indent-blankline.nvim",
  },
  event = { "BufReadPost", "BufNewFile" },
}

local EXCLUDE_FILETYPES = {
  [""] = true,
  NeogitCommitMessage = true,
  NeogitConsole = true,
  NeogitLogView = true,
  NeogitPopup = true,
  NeogitStatus = true,
  NvimTree = true,
  Outline = true,
  Trouble = true,
  alpha = true,
  snacks_dashboard = true,
  checkhealth = true,
  ["dap-repl"] = true,
  dapui_breakpoints = true,
  dapui_console = true,
  dapui_hover = true,
  dapui_scopes = true,
  dapui_stacks = true,
  dapui_watches = true,
  dashboard = true,
  dbui = true,
  floaterm = true,
  flutterToolsOutline = true,
  fugitive = true,
  fugitiveblame = true,
  fzf = true,
  fzflua_backdrop = true,
  git = true,
  gitcommit = true,
  gitrebase = true,
  help = true,
  lazy = true,
  log = true,
  lspinfo = true,
  mason = true,
  noice = true,
  notify = true,
  oil = true,
  org = true,
  orgagenda = true,
  packer = true,
  qf = true,
  startify = true,
  term = true,
  toggleterm = true,
  undotree = true,
  vista = true,
}

M.config = function()
  local rainbow = require "util.rainbow"
  -- NOTE: `hlchunk.utils.chunkHelper` and `hlchunk.mods.chunk` are internal
  -- hlchunk.nvim modules used to (1) resolve the active chunk range for rainbow
  -- color sync and (2) skip drawing hlchunk's chunk arc on col-0 top-level
  -- blocks where it would clamp to col 0 and overwrite `ibl.scope`'s line.
  -- If an upstream hlchunk update ever renames these internals, update here.
  local chunk_helper = require "hlchunk.utils.chunkHelper"
  local ChunkMod = require "hlchunk.mods.chunk"
  local Scope = require "hlchunk.utils.scope"
  local CHUNK_RANGE_RET = chunk_helper.CHUNK_RANGE_RET
  local MAX_SYNC_LINES = 10000

  if not ChunkMod._user_skip_col0_wrapped then
    local orig_render = ChunkMod.render
    ChunkMod.render = function(self, range, opts)
      if range and range.finish > range.start then
        local bufnr = range.bufnr == 0 and vim.api.nvim_get_current_buf() or range.bufnr
        if bufnr and vim.api.nvim_buf_is_valid(bufnr) then
          local start_line = vim.api.nvim_buf_get_lines(bufnr, range.start, range.start + 1, false)[1] or ""
          local end_line = vim.api.nvim_buf_get_lines(bufnr, range.finish, range.finish + 1, false)[1] or ""
          if not start_line:match "^%s" or not end_line:match "^%s" then
            return orig_render(self, Scope(range.bufnr, 0, -1), opts)
          end
        end
      end
      return orig_render(self, range, opts)
    end
    ChunkMod._user_skip_col0_wrapped = true
  end

  local scope_groups = {}
  local delimiter_to_scope = {}
  for i, slot in ipairs(rainbow.SLOTS) do
    scope_groups[i] = slot.scope
    delimiter_to_scope[slot.delimiter] = slot.scope
  end

  local default_scope_hl = scope_groups[1] or "Special"
  local last_synced_hl = nil
  local last_bufnr = nil
  local last_row = nil

  local function apply_chunk_links(target_hl, force)
    target_hl = target_hl or default_scope_hl
    if not force and target_hl == last_synced_hl then
      return
    end
    last_synced_hl = target_hl

    vim.api.nvim_set_hl(0, "HLChunk1", { link = target_hl })
    vim.api.nvim_set_hl(0, "HLChunk2", { link = "DiagnosticError" })
    vim.api.nvim_set_hl(0, "HLLineNum1", { link = target_hl })
  end

  local function resolve_rainbow_scope_hl(bufnr, range)
    local start_line = vim.api.nvim_buf_get_lines(bufnr, range.start, range.start + 1, false)[1]
    local end_line = vim.api.nvim_buf_get_lines(bufnr, range.finish, range.finish + 1, false)[1]

    local function inspect_row(row, line)
      if not line or #line == 0 then
        return nil
      end
      local extmarks = vim.api.nvim_buf_get_extmarks(bufnr, -1, { row, 0 }, { row, #line }, {
        type = "highlight",
        details = true,
      })
      for _, mark in ipairs(extmarks) do
        local scope_hl = delimiter_to_scope[mark[4] and mark[4].hl_group]
        if scope_hl then
          return scope_hl
        end
      end
      return nil
    end

    local matched = inspect_row(range.finish, end_line) or inspect_row(range.start, start_line)
    if matched then
      return matched
    end

    -- Fallback for indent-delimited blocks without rainbow-delimiters extmarks
    -- (e.g. Python/YAML or non-bracket chunks): derive nesting level from indent.
    local sw = vim.bo[bufnr].shiftwidth
    if sw <= 0 then
      sw = vim.bo[bufnr].tabstop
    end
    if sw <= 0 then
      sw = 2
    end
    local indent = math.min(vim.fn.indent(range.start + 1), vim.fn.indent(range.finish + 1))
    local depth = math.max(0, math.floor(indent / sw))
    return scope_groups[(depth % #scope_groups) + 1] or default_scope_hl
  end

  local function sync_chunk_rainbow(force)
    local bufnr = vim.api.nvim_get_current_buf()
    if
      not vim.api.nvim_buf_is_valid(bufnr)
      or vim.bo[bufnr].buftype ~= ""
      or EXCLUDE_FILETYPES[vim.bo[bufnr].filetype]
      or vim.b[bufnr].bigfile
      or vim.api.nvim_buf_line_count(bufnr) > MAX_SYNC_LINES
    then
      return
    end

    local pos = vim.api.nvim_win_get_cursor(0)
    local row = pos[1] - 1
    -- Skip redundant recomputation on horizontal cursor movement within the same line.
    if not force and bufnr == last_bufnr and row == last_row then
      return
    end
    last_bufnr = bufnr
    last_row = row

    local ok, retcode, range = pcall(chunk_helper.get_chunk_range, {
      pos = { bufnr = bufnr, row = row, col = pos[2] },
      use_treesitter = true,
    })
    if ok and retcode == CHUNK_RANGE_RET.OK and range then
      apply_chunk_links(resolve_rainbow_scope_hl(bufnr, range), force)
    elseif force then
      apply_chunk_links(last_synced_hl or default_scope_hl, true)
    end
  end

  require("hlchunk").setup {
    chunk = {
      enable = true,
      use_treesitter = true,
      priority = 100,
      duration = 150,
      delay = 150,
      error_sign = true,
      chars = {
        horizontal_line = "─",
        vertical_line = "│",
        left_top = "╭",
        left_bottom = "╰",
        right_arrow = ">",
        left_arrow = "─",
      },
      style = {
        { link = default_scope_hl },
        { link = "DiagnosticError" },
      },
      exclude_filetypes = EXCLUDE_FILETYPES,
    },
    line_num = {
      enable = true,
      use_treesitter = true,
      priority = 10,
      style = {
        { link = default_scope_hl },
      },
      exclude_filetypes = EXCLUDE_FILETYPES,
    },
    blank = { enable = false },
    indent = { enable = false },
  }

  apply_chunk_links(default_scope_hl, true)

  local group = vim.api.nvim_create_augroup("UserHlchunkRainbow", { clear = true })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "WinEnter", "BufEnter" }, {
    group = group,
    callback = function()
      sync_chunk_rainbow(false)
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function()
      -- Re-apply after hlchunk's BaseMod:setHl() and ibl's HIGHLIGHT_SETUP run.
      vim.schedule(function()
        sync_chunk_rainbow(true)
      end)
    end,
  })
end

return M
