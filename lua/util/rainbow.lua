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

-- Neovim's built-in raw X11 fallback colors for Diagnostic* groups when an
-- older colorscheme does not explicitly theme diagnostics.
local RAW_X11_DIAGNOSTIC_DEFAULTS = {
  [0xff0000] = true, -- Red
  [0xffa500] = true, -- Orange
  [0xadd8e6] = true, -- LightBlue
  [0xd3d3d3] = true, -- LightGrey
  [0x90ee90] = true, -- LightGreen
}

-- Ordered as a {7/3} star traversal around the color wheel so every adjacent
-- pair (including wrap-around Cyan -> Red) has near-complementary separation.
M.SLOTS = {
  { name = "Red", delimiter = "RainbowDelimiterRed", scope = "IblScopeRainbowRed", fallback = 0xE06C75 },
  { name = "Green", delimiter = "RainbowDelimiterGreen", scope = "IblScopeRainbowGreen", fallback = 0x98C379 },
  { name = "Violet", delimiter = "RainbowDelimiterViolet", scope = "IblScopeRainbowViolet", fallback = 0xC678DD },
  { name = "Yellow", delimiter = "RainbowDelimiterYellow", scope = "IblScopeRainbowYellow", fallback = 0xE5C07B },
  { name = "Blue", delimiter = "RainbowDelimiterBlue", scope = "IblScopeRainbowBlue", fallback = 0x61AFEF },
  { name = "Orange", delimiter = "RainbowDelimiterOrange", scope = "IblScopeRainbowOrange", fallback = 0xD19A66 },
  { name = "Cyan", delimiter = "RainbowDelimiterCyan", scope = "IblScopeRainbowCyan", fallback = 0x56B6C2 },
}

local SYNTAX_CANDIDATE_GROUPS = {
  "@keyword.exception",
  "Exception",
  "@keyword",
  "Keyword",
  "Statement",
  "@type",
  "Type",
  "@function",
  "Function",
  "@string",
  "String",
  "@constant",
  "@number",
  "Constant",
  "Number",
  "PreProc",
  "Special",
  "Identifier",
  "Operator",
  "@property",
  "@variable.parameter",
  "Title",
  "Directory",
  "Question",
}

local DIAGNOSTIC_CANDIDATE_GROUPS = {
  "DiagnosticError",
  "DiagnosticWarn",
  "DiagnosticInfo",
  "DiagnosticHint",
  "DiagnosticOk",
}

local TERMINAL_COLOR_VARS = {
  "terminal_color_1",
  "terminal_color_2",
  "terminal_color_3",
  "terminal_color_4",
  "terminal_color_5",
  "terminal_color_6",
  "terminal_color_9",
  "terminal_color_10",
  "terminal_color_11",
  "terminal_color_12",
  "terminal_color_13",
  "terminal_color_14",
}

local MIN_BG_DISTANCE = 110
local MIN_PAIR_DISTANCE = 95
local MIN_CHROMATIC_SAT = 0.14

local autocmd_registered = false

local function theme_defines_rainbow_delimiters()
  local distinct = {}
  local has_non_default = false

  for _, slot in ipairs(M.SLOTS) do
    local hl = highlight.get(slot.delimiter)
    if hl and hl.fg then
      if hl.fg ~= M.PLUGIN_DEFAULTS[slot.delimiter] then
        has_non_default = true
      end
      distinct[hl.fg] = true
    end
  end

  if not has_non_default then
    return false
  end

  local count = 0
  for _ in pairs(distinct) do
    count = count + 1
  end
  return count >= 5
end

local function add_candidate(pool, seen, color, normal_bg)
  local num = highlight.parse_color(color)
  if not num or seen[num] then
    return
  end

  if normal_bg and highlight.distance(num, normal_bg) < MIN_BG_DISTANCE then
    return
  end

  seen[num] = true
  local h, s, l = highlight.to_hsl(num)
  table.insert(pool, { color = num, h = h, s = s, l = l })
end

local function collect_theme_candidates(normal_bg)
  local pool = {}
  local seen = {}

  for _, group in ipairs(SYNTAX_CANDIDATE_GROUPS) do
    local fg = highlight.first({ group }, "fg", nil)
    if fg then
      add_candidate(pool, seen, fg, normal_bg)
    end
  end

  for _, var in ipairs(TERMINAL_COLOR_VARS) do
    local color = vim.g[var]
    if color then
      add_candidate(pool, seen, color, normal_bg)
    end
  end

  for _, group in ipairs(DIAGNOSTIC_CANDIDATE_GROUPS) do
    local fg = highlight.first({ group }, "fg", nil)
    if fg and not RAW_X11_DIAGNOSTIC_DEFAULTS[fg] then
      add_candidate(pool, seen, fg, normal_bg)
    end
  end

  return pool
end

local function hue_distance(h1, h2)
  local d = math.abs(h1 - h2) % 360
  return d > 180 and (360 - d) or d
end

local function palette_separation(a, b)
  local rgb_d = highlight.distance(a.color, b.color)
  if a.s >= MIN_CHROMATIC_SAT and b.s >= MIN_CHROMATIC_SAT then
    -- Strongly reward distinct hues so we spread around the full color wheel
    -- instead of picking multiple shades of the same hue (e.g. dark + light red).
    return rgb_d + hue_distance(a.h, b.h) * 2.5
  end
  return rgb_d
end

local function select_distinct_colors(pool, target_count)
  local chromatic = {}
  local achromatic = {}
  for _, item in ipairs(pool) do
    if item.s >= MIN_CHROMATIC_SAT then
      table.insert(chromatic, item)
    else
      table.insert(achromatic, item)
    end
  end

  local candidates = #chromatic >= 3 and chromatic or pool
  local selected = {}

  local function pick_from(list, min_rgb_dist, min_hue_dist)
    if #selected == 0 and #list > 0 then
      -- Seed with the most chromatic candidate in the list.
      local best_idx = 1
      for i = 2, #list do
        if list[i].s > list[best_idx].s then
          best_idx = i
        end
      end
      table.insert(selected, list[best_idx])
    end

    while #selected < target_count do
      local best_item = nil
      local best_score = -1

      for _, cand in ipairs(list) do
        local min_score = math.huge
        local min_rgb = math.huge
        local min_hue = math.huge

        for _, chosen in ipairs(selected) do
          local rgb_d = highlight.distance(cand.color, chosen.color)
          local hue_d = (cand.s >= MIN_CHROMATIC_SAT and chosen.s >= MIN_CHROMATIC_SAT)
              and hue_distance(cand.h, chosen.h)
            or 180
          local score = palette_separation(cand, chosen)
          if rgb_d < min_rgb then
            min_rgb = rgb_d
          end
          if hue_d < min_hue then
            min_hue = hue_d
          end
          if score < min_score then
            min_score = score
          end
        end

        if min_rgb >= min_rgb_dist and min_hue >= min_hue_dist and min_score > best_score then
          best_score = min_score
          best_item = cand
        end
      end

      if not best_item then
        break
      end
      table.insert(selected, best_item)
    end
  end

  -- Pass 1: strongly prefer distinct hues around the entire color wheel.
  pick_from(candidates, MIN_PAIR_DISTANCE, 24)
  -- Pass 2: relax hue floor if the theme palette has fewer than 7 distinct hues.
  if #selected < target_count then
    pick_from(candidates, MIN_PAIR_DISTANCE, 0)
  end
  -- Pass 3: include achromatic theme tones only if still short.
  if #selected < target_count and candidates ~= pool then
    pick_from(achromatic, MIN_PAIR_DISTANCE, 0)
  end

  return selected
end

local function fill_hue_gaps(selected, target_count, normal_bg)
  local is_dark_bg = not normal_bg or highlight.contrast_fg(normal_bg, 0, 1) == 1
  local avg_s, avg_l = 0, 0
  local chromatic_n = 0

  for _, item in ipairs(selected) do
    if item.s >= MIN_CHROMATIC_SAT then
      avg_s = avg_s + item.s
      avg_l = avg_l + item.l
      chromatic_n = chromatic_n + 1
    end
  end

  local synth_s = chromatic_n > 0 and math.max(0.32, math.min(0.72, avg_s / chromatic_n)) or 0.48
  local synth_l = chromatic_n > 0 and math.max(0.35, math.min(0.75, avg_l / chromatic_n))
    or (is_dark_bg and 0.68 or 0.42)

  while #selected < target_count do
    if #selected == 0 then
      local c = highlight.from_hsl(0, synth_s, synth_l)
      table.insert(selected, { color = c, h = 0, s = synth_s, l = synth_l })
    else
      local hues = {}
      for i, item in ipairs(selected) do
        hues[i] = item.h
      end
      table.sort(hues)

      local best_gap = -1
      local best_hue = 0
      for i = 1, #hues do
        local next_h = i < #hues and hues[i + 1] or (hues[1] + 360)
        local gap = next_h - hues[i]
        if gap > best_gap then
          best_gap = gap
          best_hue = (hues[i] + gap / 2) % 360
        end
      end

      local c = highlight.from_hsl(best_hue, synth_s, synth_l)
      table.insert(selected, { color = c, h = best_hue, s = synth_s, l = synth_l })
    end
  end
end

local function order_for_max_adjacent_contrast(selected)
  -- Sort around the hue wheel, rotate so index 1 starts closest to red (0 deg),
  -- then traverse by step 3 ({7/3} star polygon) so every adjacent transition
  -- (and wrap-around 7 -> 1) jumps ~154 degrees across the color wheel.
  table.sort(selected, function(a, b)
    return a.h < b.h
  end)

  local n = #selected
  local start_idx = 1
  local best_red_dist = math.huge
  for i, item in ipairs(selected) do
    local d = math.min(item.h, 360 - item.h)
    if d < best_red_dist then
      best_red_dist = d
      start_idx = i
    end
  end

  local wheel = {}
  for i = 0, n - 1 do
    wheel[i + 1] = selected[((start_idx - 1 + i) % n) + 1].color
  end

  local ordered = {}
  local step = n == 7 and 3 or math.max(1, math.floor(n / 2))
  for i = 0, n - 1 do
    ordered[i + 1] = wheel[((i * step) % n) + 1]
  end
  return ordered
end

---@return { normal_fg?: integer, normal_bg?: integer, dark_fg: integer, light_fg: integer, colors: integer[] }
function M.resolve()
  local normal_hl = highlight.get "Normal" or {}
  local normal_fg = normal_hl.fg
  local normal_bg = normal_hl.bg
  local count = #M.SLOTS
  local colors = {}

  if vim.g.rainbow_delimiters_color_strategy == "fixed" then
    for i, slot in ipairs(M.SLOTS) do
      colors[i] = slot.fallback
    end
  elseif theme_defines_rainbow_delimiters() then
    -- Respect themes that explicitly craft `RainbowDelimiter*`, already ordered
    -- in {7/3} star sequence (Red, Green, Violet, Yellow, Blue, Orange, Cyan).
    for i, slot in ipairs(M.SLOTS) do
      colors[i] = highlight.first({ slot.delimiter }, "fg", slot.fallback)
    end
  else
    local pool = collect_theme_candidates(normal_bg)
    local selected = select_distinct_colors(pool, count)
    fill_hue_gaps(selected, count, normal_bg)
    colors = order_for_max_adjacent_contrast(selected)
  end

  -- Pick theme-matched dark and light text candidates for pill/marker badges.
  local dark_fg = 0x101010
  local light_fg = 0xf8f8f8
  if normal_bg and normal_fg then
    if highlight.contrast_fg(normal_bg, 0, 1) == 1 then
      dark_fg = normal_bg
      light_fg = normal_fg
    else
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
