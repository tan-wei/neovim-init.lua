---@type LazyPluginSpec
local M = {
  "nvim-mini/mini.nvim",
  event = { "BufReadPost", "BufNewFile", "CmdlineEnter" },
}

local function apply_highlights()
  local function get_hl(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
  end

  local normal = get_hl "Normal"
  local diagnostic_warn = get_hl "DiagnosticWarn"
  local warning_msg = get_hl "WarningMsg"
  local search = get_hl "Search"
  local inc_search = get_hl "IncSearch"
  local visual = get_hl "Visual"

  vim.api.nvim_set_hl(0, "UnicodeHighlight", {
    fg = diagnostic_warn.fg or warning_msg.fg or inc_search.bg or normal.fg or "#ffd866",
    bg = search.bg or inc_search.bg or visual.bg or "#6b5300",
    bold = true,
  })
end

M.config = function()
  apply_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("unicode-highlight", { clear = true }),
    callback = apply_highlights,
  })

  require("mini.hipatterns").setup {
    highlighters = {
      suspicious_unicode = require("util.unicode_highlight").highlighter(),
    },
  }

  -- Split and join arguments (managed explicitly via gS in lua/user/keymap/plain.lua)
  require("mini.splitjoin").setup {
    mappings = {
      toggle = "",
      split = "",
      join = "",
    },
  }

  -- 2D cursor jump within visible lines (invoked explicitly via <leader>jv / <leader>jl)
  require("mini.jump2d").setup {
    mappings = {
      start_jumping = "",
    },
  }

  -- Text edit operators (managed explicitly via g=, gm, gs in lua/user/keymap/plain.lua)
  -- gx (exchange) disabled: conflicts with gx.nvim
  -- gr (replace) disabled: conflicts with LSP references mapping
  require("mini.operators").setup {
    evaluate = { prefix = "" },
    exchange = { prefix = "" },
    multiply = { prefix = "" },
    replace = { prefix = "" },
    sort = { prefix = "" },
  }

  -- Track and reuse file system visits
  require("mini.visits").setup()

  -- Command-line autocorrect and range autopeek (autocomplete stays disabled
  -- because blink.cmp handles cmdline completion).
  require("mini.cmdline").setup {
    autocomplete = { enable = false },
    autocorrect = { enable = true },
    autopeek = {
      enable = true,
      n_context = 1,
    },
  }
end

return M
