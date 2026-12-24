---@type LazyPluginSpec
local M = {
  "folke/flash.nvim",
  event = "VeryLazy",
}

local RAINBOW_LABEL_PREFIX = "FlashRainbowLabel"

local state_caches = setmetatable({}, { __mode = "k" })

local function apply_flash_rainbow_highlights()
  local highlight = require "util.highlight"
  local rainbow = require "util.rainbow"
  local palette = rainbow.resolve()

  for i, bg in ipairs(palette.colors) do
    local fg = highlight.contrast_fg(bg, palette.dark_fg, palette.light_fg)
    vim.api.nvim_set_hl(0, RAINBOW_LABEL_PREFIX .. i, {
      bg = bg,
      fg = fg,
      bold = true,
    })
  end
end

local function format_theme_rainbow_label(opts)
  local count = #require("util.rainbow").SLOTS
  local cache = state_caches[opts.state]
  if not cache then
    cache = { map = {}, count = 0 }
    state_caches[opts.state] = cache
  end

  local match = opts.match
  local buf = match.win and vim.api.nvim_win_is_valid(match.win) and vim.api.nvim_win_get_buf(match.win) or 0
  local key
  if match.depth ~= nil then
    key = "depth:" .. tostring(match.depth)
  else
    key = ("%d:%d:%d"):format(buf, match.pos[1], match.pos[2])
  end

  local hl = cache.map[key]
  if not hl then
    cache.count = cache.count + 1
    local idx = ((cache.count - 1) % count) + 1
    hl = RAINBOW_LABEL_PREFIX .. idx
    cache.map[key] = hl
  end

  return { { match.label, hl } }
end

M.opts = {
  modes = {
    char = {
      enabled = false,
      jump_labels = false,
    },
  },
  search = {
    exclude = {
      "notify",
      "cmp_menu",
      "noice",
      "flash_prompt",
      function(win)
        return not vim.api.nvim_win_get_config(win).focusable
      end,
      "NvimTree",
    },
    highlight = {
      backdrop = true,
    },
  },
  label = {
    rainbow = {
      -- Disabled so flash.nvim does not override labels with hardcoded Tailwind colors;
      -- theme-native rainbow labels are supplied through `label.format` instead.
      enabled = false,
    },
    format = format_theme_rainbow_label,
  },
}

M.config = function(_, opts)
  require("flash").setup(opts)
  apply_flash_rainbow_highlights()

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserFlashThemeRainbow", { clear = true }),
    callback = apply_flash_rainbow_highlights,
  })
end

return M
