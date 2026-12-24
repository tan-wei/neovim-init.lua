local M = {}

---@param name string
---@param opts? vim.api.keyset.get_hl_info
---@return vim.api.keyset.highlight?
function M.get(name, opts)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, vim.tbl_extend("force", { name = name, link = false }, opts or {}))
  if not ok or vim.tbl_isempty(hl) then
    return nil
  end
  return hl
end

---@param names string[]
---@param key string
---@param fallback? any
---@param opts? vim.api.keyset.get_hl_info
---@return any
function M.first(names, key, fallback, opts)
  for _, name in ipairs(names) do
    local hl = M.get(name, opts)
    if hl and hl[key] ~= nil then
      return hl[key]
    end
  end
  return fallback
end

---@param color? integer|string
---@return integer?
function M.parse_color(color)
  if type(color) == "number" then
    return math.floor(color)
  end

  if type(color) == "string" then
    local hex = color:match "^#?(%x%x%x%x%x%x)$"
    if hex then
      return tonumber(hex, 16)
    end
  end

  return nil
end

---@param color? integer
---@return string?
function M.hex(color)
  if color == nil then
    return nil
  end
  return string.format("#%06x", color)
end

---@param fg integer|string
---@param bg integer|string
---@param alpha number 0.0 = bg, 1.0 = fg
---@return integer?
function M.blend(fg, bg, alpha)
  local fg_num = M.parse_color(fg)
  local bg_num = M.parse_color(bg)
  if not fg_num or not bg_num then
    return fg_num or bg_num
  end

  local t = math.max(0, math.min(1, alpha))
  local fr = math.floor(fg_num / 0x10000) % 0x100
  local fg_g = math.floor(fg_num / 0x100) % 0x100
  local fb = fg_num % 0x100

  local br = math.floor(bg_num / 0x10000) % 0x100
  local bg_g = math.floor(bg_num / 0x100) % 0x100
  local bb = bg_num % 0x100

  local r = math.floor(br + (fr - br) * t + 0.5)
  local g = math.floor(bg_g + (fg_g - bg_g) * t + 0.5)
  local b = math.floor(bb + (fb - bb) * t + 0.5)

  return r * 0x10000 + g * 0x100 + b
end

---@param bg integer|string
---@param dark_fg? integer|string
---@param light_fg? integer|string
---@return integer
function M.contrast_fg(bg, dark_fg, light_fg)
  local dark = M.parse_color(dark_fg) or 0x101010
  local light = M.parse_color(light_fg) or 0xf8f8f8
  local bg_num = M.parse_color(bg)
  if not bg_num then
    return light
  end

  local r = math.floor(bg_num / 0x10000) % 0x100
  local g = math.floor(bg_num / 0x100) % 0x100
  local b = bg_num % 0x100
  local luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255

  return luminance > 0.5 and dark or light
end

---@param color integer|string
---@return number?, number?, number? h (0..360), s (0..1), l (0..1)
function M.to_hsl(color)
  local num = M.parse_color(color)
  if not num then
    return nil, nil, nil
  end

  local r = (math.floor(num / 0x10000) % 0x100) / 255
  local g = (math.floor(num / 0x100) % 0x100) / 255
  local b = (num % 0x100) / 255

  local max_c = math.max(r, g, b)
  local min_c = math.min(r, g, b)
  local l = (max_c + min_c) / 2
  local d = max_c - min_c

  if d == 0 then
    return 0, 0, l
  end

  local s = l > 0.5 and (d / (2 - max_c - min_c)) or (d / (max_c + min_c))
  local h
  if max_c == r then
    h = ((g - b) / d + (g < b and 6 or 0)) * 60
  elseif max_c == g then
    h = ((b - r) / d + 2) * 60
  else
    h = ((r - g) / d + 4) * 60
  end

  return h, s, l
end

---@param h number 0..360
---@param s number 0..1
---@param l number 0..1
---@return integer
function M.from_hsl(h, s, l)
  h = h % 360
  s = math.max(0, math.min(1, s))
  l = math.max(0, math.min(1, l))

  local c = (1 - math.abs(2 * l - 1)) * s
  local x = c * (1 - math.abs((h / 60) % 2 - 1))
  local m = l - c / 2

  local r, g, b
  if h < 60 then
    r, g, b = c, x, 0
  elseif h < 120 then
    r, g, b = x, c, 0
  elseif h < 180 then
    r, g, b = 0, c, x
  elseif h < 240 then
    r, g, b = 0, x, c
  elseif h < 300 then
    r, g, b = x, 0, c
  else
    r, g, b = c, 0, x
  end

  local ri = math.floor((r + m) * 255 + 0.5)
  local gi = math.floor((g + m) * 255 + 0.5)
  local bi = math.floor((b + m) * 255 + 0.5)
  return ri * 0x10000 + gi * 0x100 + bi
end

--- Perceptual redmean color distance (0 = identical, ~765 = black vs white).
---@param c1 integer|string
---@param c2 integer|string
---@return number
function M.distance(c1, c2)
  local n1 = M.parse_color(c1)
  local n2 = M.parse_color(c2)
  if not n1 or not n2 then
    return 0
  end

  local r1, g1, b1 = math.floor(n1 / 0x10000) % 0x100, math.floor(n1 / 0x100) % 0x100, n1 % 0x100
  local r2, g2, b2 = math.floor(n2 / 0x10000) % 0x100, math.floor(n2 / 0x100) % 0x100, n2 % 0x100
  local rmean = (r1 + r2) / 2
  local dr, dg, db = r1 - r2, g1 - g2, b1 - b2
  return math.sqrt(((2 + rmean / 256) * dr * dr) + (4 * dg * dg) + ((2 + (255 - rmean) / 256) * db * db))
end

---@param names string[]
---@param key string
---@param fallback? string
---@param opts? vim.api.keyset.get_hl_info
---@return string?
function M.first_hex(names, key, fallback, opts)
  return M.hex(M.first(names, key, nil, opts)) or fallback
end

return M
