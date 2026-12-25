---@type LazyPluginSpec
local M = {
  "mvllow/modes.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.config = function()
  local highlight = require "util.highlight"

  local function apply_mode_base_highlights()
    local base_colors = {
      ModesCopy = highlight.first_hex({ "DiagnosticWarn", "WarningMsg" }, "fg", "#f5c359"),
      ModesDelete = highlight.first_hex({ "DiagnosticError", "ErrorMsg" }, "fg", "#c75c6a"),
      ModesFormat = highlight.first_hex({ "DiagnosticInfo", "Special" }, "fg", "#c79585"),
      ModesInsert = highlight.first_hex({ "DiagnosticOk", "String" }, "fg", "#78ccc5"),
      ModesReplace = highlight.first_hex({ "DiagnosticError", "Substitute" }, "fg", "#c75c6a"),
      ModesVisual = highlight.first_hex({ "Visual", "Search" }, "bg", "#9745be"),
    }

    for group, bg in pairs(base_colors) do
      vim.api.nvim_set_hl(0, group, { bg = bg })
    end
  end

  -- Register before modes.setup() so base highlight groups refresh right
  -- before modes.nvim's own ColorScheme callback re-blends them.
  apply_mode_base_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserModesHighlights", { clear = true }),
    callback = apply_mode_base_highlights,
  })

  require("modes").setup {
    colors = {},
    ignore = {
      "NvimTree",
      "Outline",
      "fzf",
      "fzflua_backdrop",
      "Trouble",
      "alpha",
      "snacks_dashboard",
      "checkhealth",
      "dapui_breakpoints",
      "dapui_console",
      "dapui_scopes",
      "dapui_stacks",
      "dapui_watches",
      "dbui",
      "fugitive",
      "gitcommit",
      "help",
      "lazy",
      "lspinfo",
      "mason",
      "neogit",
      "noice",
      "notify",
      "qf",
      "toggleterm",
      "trouble",
      "atone",
      "undotree",
    },
    set_number = false,
    set_cursor = true,
    set_cursorline = true,
    set_signcolumn = false,
  }
end

return M
