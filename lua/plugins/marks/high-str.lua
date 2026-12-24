---@type LazyPluginSpec
local M = {
  "pocco81/high-str.nvim",
  cmd = { "HSHighlight", "HSRmHighlight", "HSExport", "HSImport" },
}

local HIGHLIGHT_BLEND_ALPHA = 0.78

local function build_theme_highlight_colors()
  local highlight = require "util.highlight"
  local rainbow = require "util.rainbow"
  local palette = rainbow.resolve()

  local function entry(color, alpha)
    local bg = palette.normal_bg and highlight.blend(color, palette.normal_bg, alpha) or color
    local fg = highlight.contrast_fg(bg, palette.dark_fg, palette.light_fg)
    return { highlight.hex(bg), highlight.hex(fg) }
  end

  local surface = palette.normal_fg
      and palette.normal_bg
      and highlight.blend(palette.normal_fg, palette.normal_bg, 0.28)
    or highlight.first({ "Visual", "CursorLine" }, "bg", 0x3b4261)

  local colors = {
    color_0 = entry(surface, 1.0),
    color_8 = entry(palette.colors[2], 0.45),
    color_9 = entry(palette.colors[6], 0.45),
  }

  for i = 1, 7 do
    colors["color_" .. i] = entry(palette.colors[i], HIGHLIGHT_BLEND_ALPHA)
  end

  return colors
end

local function apply_high_str_theme(high_str, base_opts)
  high_str.setup(vim.tbl_deep_extend("force", base_opts, {
    highlight_colors = build_theme_highlight_colors(),
  }))

  local ok_colors, hs_colors = pcall(require, "high-str.tools.tool-highlight.modules.colors")
  if ok_colors and type(hs_colors.parse_colors) == "function" then
    pcall(hs_colors.parse_colors)
  end
end

M.opts = {
  verbosity = 0,
  saving_path = vim.fn.stdpath "data" .. "/highstr/",
}

M.config = function(_, opts)
  local high_str = require "high-str"
  apply_high_str_theme(high_str, opts)

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserHighStrThemeRainbow", { clear = true }),
    callback = function()
      apply_high_str_theme(high_str, opts)
    end,
  })
end

return M
