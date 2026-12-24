local highlight = require "util.highlight"

local M = {}

-- `rainbow-delimiters.nvim` injects these hardcoded Gruvbox hexes on every
-- ColorScheme event (`default = true`). Detect them so we do not mistake
-- plugin defaults for genuine colorscheme-defined RainbowDelimiter* groups.
M.PLUGIN_DEFAULTS = {
  RainbowDelimiterRed = 0xcc241d,
  RainbowDelimiterOrange = 0xd65d0e,
  RainbowDelimiterYellow = 0xd79921,
  RainbowDelimiterGreen = 0x689d6a,
  RainbowDelimiterCyan = 0xa89984,
  RainbowDelimiterBlue = 0x458588,
  RainbowDelimiterViolet = 0xb16286,
}

M.SLOTS = {
  {
    name = "Red",
    delimiter = "RainbowDelimiterRed",
    scope = "IblScopeRainbowRed",
    sources = { "@keyword.exception", "Exception", "PreProc", "Statement" },
    terminal = "terminal_color_1",
    fallback = 0xE06C75,
  },
  {
    name = "Yellow",
    delimiter = "RainbowDelimiterYellow",
    scope = "IblScopeRainbowYellow",
    sources = { "@type", "Type", "PreProc" },
    terminal = "terminal_color_3",
    fallback = 0xE5C07B,
  },
  {
    name = "Blue",
    delimiter = "RainbowDelimiterBlue",
    scope = "IblScopeRainbowBlue",
    sources = { "@function", "Function", "Identifier" },
    terminal = "terminal_color_4",
    fallback = 0x61AFEF,
  },
  {
    name = "Orange",
    delimiter = "RainbowDelimiterOrange",
    scope = "IblScopeRainbowOrange",
    sources = { "@number", "@constant", "Constant", "Number", "Boolean" },
    terminal = "terminal_color_9",
    fallback = 0xD19A66,
  },
  {
    name = "Green",
    delimiter = "RainbowDelimiterGreen",
    scope = "IblScopeRainbowGreen",
    sources = { "@string", "String", "Character" },
    terminal = "terminal_color_2",
    fallback = 0x98C379,
  },
  {
    name = "Violet",
    delimiter = "RainbowDelimiterViolet",
    scope = "IblScopeRainbowViolet",
    sources = { "@keyword", "Keyword", "Statement", "Conditional" },
    terminal = "terminal_color_5",
    fallback = 0xC678DD,
  },
  {
    name = "Cyan",
    delimiter = "RainbowDelimiterCyan",
    scope = "IblScopeRainbowCyan",
    sources = { "Special", "@constructor", "@property", "Identifier", "Include" },
    terminal = "terminal_color_6",
    fallback = 0x56B6C2,
  },
}

local autocmd_registered = false

local function theme_defines_rainbow_delimiters()
  for _, slot in ipairs(M.SLOTS) do
    local hl = highlight.get(slot.delimiter)
    if hl and hl.fg and hl.fg ~= M.PLUGIN_DEFAULTS[slot.delimiter] then
      return true
    end
  end
  return false
end

local function resolve_slot_fg(slot, normal_bg, use_native_rainbow)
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

---@return { normal_fg?: integer, normal_bg?: integer, dark_fg: integer, light_fg: integer, colors: integer[] }
function M.resolve()
  local normal_hl = highlight.get "Normal" or {}
  local normal_fg = normal_hl.fg
  local normal_bg = normal_hl.bg
  local use_native_rainbow = theme_defines_rainbow_delimiters()

  local colors = {}
  for i, slot in ipairs(M.SLOTS) do
    colors[i] = resolve_slot_fg(slot, normal_bg, use_native_rainbow)
  end

  -- Pick theme-matched dark and light text candidates for pill/marker badges.
  local dark_fg = 0x101010
  local light_fg = 0xf8f8f8
  if normal_bg and normal_fg then
    if highlight.contrast_fg(normal_bg, 0, 1) == 1 then
      -- Dark colorscheme: Normal.bg is dark, Normal.fg is light.
      dark_fg = normal_bg
      light_fg = normal_fg
    else
      -- Light colorscheme: Normal.fg is dark, Normal.bg is light.
      dark_fg = normal_fg
      light_fg = normal_bg
    end
  end

  return {
    normal_fg = normal_fg,
    normal_bg = normal_bg,
    dark_fg = dark_fg,
    light_fg = light_fg,
    colors = colors,
  }
end

---@return { normal_fg?: integer, normal_bg?: integer, dark_fg: integer, light_fg: integer, colors: integer[] }
function M.apply_delimiters()
  local palette = M.resolve()
  for i, slot in ipairs(M.SLOTS) do
    vim.api.nvim_set_hl(0, slot.delimiter, { fg = palette.colors[i] })
  end
  return palette
end

function M.delimiter_groups()
  local groups = {}
  for i, slot in ipairs(M.SLOTS) do
    groups[i] = slot.delimiter
  end
  return groups
end

function M.setup()
  M.apply_delimiters()

  if autocmd_registered then
    return
  end
  autocmd_registered = true

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserThemeRainbowDelimiters", { clear = true }),
    callback = function()
      M.apply_delimiters()
    end,
  })
end

return M
