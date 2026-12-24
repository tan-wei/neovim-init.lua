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

---@param names string[]
---@param key string
---@param fallback? string
---@param opts? vim.api.keyset.get_hl_info
---@return string?
function M.first_hex(names, key, fallback, opts)
  return M.hex(M.first(names, key, nil, opts)) or fallback
end

return M
