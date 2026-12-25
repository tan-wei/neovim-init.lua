---@type LazyPluginSpec
local M = {
  "folke/flash.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

local function apply_flash_rainbow_palette()
  local highlight = require "util.highlight"
  local rainbow = require "util.rainbow"
  local flash_rainbow = require "flash.rainbow"
  local palette = rainbow.resolve()

  local names = {}
  for i, bg in ipairs(palette.colors) do
    local name = "theme" .. i
    local bg_hex = highlight.hex(bg):sub(2)
    local fg_hex = highlight.hex(highlight.contrast_fg(bg, palette.dark_fg, palette.light_fg)):sub(2)

    names[i] = name
    -- Populate bg across shades 100..800 and contrast fg at flash.rainbow's
    -- fg lookup shades (50 / 900 / 950) so every shade works cleanly.
    flash_rainbow.colors[name] = {
      [50] = fg_hex,
      [100] = bg_hex,
      [200] = bg_hex,
      [300] = bg_hex,
      [400] = bg_hex,
      [500] = bg_hex,
      [600] = bg_hex,
      [700] = bg_hex,
      [800] = bg_hex,
      [900] = fg_hex,
      [950] = fg_hex,
    }
  end

  flash_rainbow.rainbow = names
  flash_rainbow.hl = {}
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
      enabled = true,
      shade = 5,
    },
  },
}

M.config = function(_, opts)
  require("flash").setup(opts)
  apply_flash_rainbow_palette()

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserFlashThemeRainbow", { clear = true }),
    callback = apply_flash_rainbow_palette,
  })
end

return M
