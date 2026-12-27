---@type LazyPluginSpec
local M = {
  "gen740/SmoothCursor.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

local SMOOTH_CURSOR_RAINBOW_LINKS = {
  SmoothCursorRed = "RainbowDelimiterRed",
  SmoothCursorOrange = "RainbowDelimiterOrange",
  SmoothCursorYellow = "RainbowDelimiterYellow",
  SmoothCursorGreen = "RainbowDelimiterGreen",
  SmoothCursorAqua = "RainbowDelimiterCyan",
  SmoothCursorBlue = "RainbowDelimiterBlue",
  SmoothCursorPurple = "RainbowDelimiterViolet",
}

local function resolve_head_fg()
  for _, group in ipairs { "CursorLineNr", "Special", "Normal" } do
    local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
    if hl and hl.fg then
      return hl.fg
    end
  end
  return nil
end

local function apply_smoothcursor_highlights()
  local rainbow = require "util.rainbow"
  rainbow.setup()

  local head_fg = resolve_head_fg()
  if head_fg then
    vim.api.nvim_set_hl(0, "SmoothCursor", { fg = head_fg })
  else
    vim.api.nvim_set_hl(0, "SmoothCursor", { link = "CursorLineNr" })
  end

  for sc_group, rainbow_group in pairs(SMOOTH_CURSOR_RAINBOW_LINKS) do
    vim.api.nvim_set_hl(0, sc_group, { link = rainbow_group })
  end
end

M.config = function()
  require("smoothcursor").setup {
    fancy = {
      enable = true,
    },
    disabled_filetypes = {
      "lazy",
      "NvimTree",
      "qf",
      "help",
      "Outline",
      "toggleterm",
      "alpha",
      "snacks_dashboard",
      "mason",
      "checkhealth",
      "noice",
      "notify",
      "fugitive",
      "neogit",
      "atone",
      "undotree",
      "trouble",
      "fzf",
      "fzflua_backdrop",
      "dapui_breakpoints",
      "dapui_stacks",
      "dapui_scopes",
      "dapui_console",
      "dapui_watches",
    },
    disable_float_win = true,
  }

  apply_smoothcursor_highlights()

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserSmoothCursorRainbow", { clear = true }),
    callback = apply_smoothcursor_highlights,
  })
end

return M
