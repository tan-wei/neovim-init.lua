-- This module implements Unicode character highlighting logic ported from
-- VS Code's built-in Unicode highlighter.
--
-- Reference source:
--   https://github.com/microsoft/vscode/blob/main/src/vs/editor/common/services/unicodeTextModelHighlighter.ts
--   https://github.com/microsoft/vscode/blob/main/src/vs/base/common/strings.ts
--
-- Key differences from VS Code:
--   - Uses mini.hipatterns for rendering instead of editor decorations.
--   - No workspace trust concept; always runs in "trusted" mode.
--   - No hover UI or quick actions to exclude characters.
--   - Comment detection uses Tree-sitter captures instead of tokenization.
--   - Locale detection reads LC_ALL/LC_CTYPE/LANG instead of VS Code's
--     platform.language / Intl.NumberFormat.
--
-- The data tables (lua/data/unicode_highlight_data.lua) are generated from
-- VS Code's strings.ts via scripts/update_vscode_unicode_data.lua.

local data = require "data.unicode_highlight_data"

local M = {}

-- Default options matching VS Code's trusted workspace defaults:
--   ambiguousCharacters=true, invisibleCharacters=true,
--   nonBasicASCII=false, includeComments=false, includeStrings=true
-- (includeStrings is not implemented here; mini.hipatterns applies to all text.)
local default_options = {
  ambiguous_characters = true,
  invisible_characters = true,
  include_comments = false,
  allowed_characters = {},
  allowed_locales = nil,
}

-- Convert a flat [codepoint, primary, codepoint, primary, ...] array
-- from the ambiguous data table into a map { [codepoint] = primary }.
local function array_to_map(array)
  local map = {}
  for index = 1, #array, 2 do
    map[array[index]] = array[index + 1]
  end
  return map
end

-- Intersect two ambiguous maps: only keep entries present in both.
-- This mirrors VS Code's intersectMaps() for locale-specific filtering.
local function intersect_maps(left, right)
  if left == nil then
    return vim.deepcopy(right)
  end

  local result = {}
  for key, value in pairs(left) do
    if right[key] ~= nil then
      result[key] = value
    end
  end
  return result
end

-- Normalize a locale string (e.g. "zh_CN.UTF-8" -> "zh-hans") to match
-- the keys used in the ambiguous data table.
local function normalize_locale(locale)
  if type(locale) ~= "string" or locale == "" then
    return nil
  end

  locale = locale:gsub("[.@].*$", ""):gsub("_", "-"):lower()
  if locale == "zh-cn" or locale == "zh-sg" or locale == "zh-hans" then
    return "zh-hans"
  end
  if locale == "zh-tw" or locale == "zh-hk" or locale == "zh-mo" or locale == "zh-hant" then
    return "zh-hant"
  end
  if locale == "pt-br" then
    return "pt-BR"
  end
  if data.ambiguous[locale] ~= nil then
    return locale
  end

  local primary = locale:match "^([^-]+)"
  if data.ambiguous[primary] ~= nil then
    return primary
  end
end

-- Collect allowed locales from environment variables, mirroring VS Code's
-- resolution of _os locale via Intl.NumberFormat and _vscode via platform.language.
local function default_allowed_locales()
  local locales = {}
  for _, env_name in ipairs { "LC_ALL", "LC_CTYPE", "LANG" } do
    local locale = normalize_locale(vim.env[env_name])
    if locale ~= nil then
      locales[locale] = true
    end
  end
  return vim.tbl_keys(locales)
end

-- Build the final ambiguous character map by merging _common entries with
-- locale-specific entries (intersected across all allowed locales).
-- This mirrors VS Code's AmbiguousCharacters.getInstance(locales).
local function build_ambiguous_map(allowed_locales)
  local locales = {}
  for _, locale in ipairs(allowed_locales or default_allowed_locales()) do
    locale = normalize_locale(locale)
    if locale ~= nil and data.ambiguous[locale] ~= nil then
      table.insert(locales, locale)
    end
  end
  if #locales == 0 then
    locales = { "_default" }
  end

  local language_map = nil
  for _, locale in ipairs(locales) do
    language_map = intersect_maps(language_map, array_to_map(data.ambiguous[locale]))
  end

  local result = array_to_map(data.ambiguous._common)
  for codepoint, primary in pairs(language_map or {}) do
    result[codepoint] = primary
  end
  return result
end

-- Build a set of invisible code points from all locale entries in the data table.
-- VS Code's InvisibleCharacters.codePoints is a flat set; here we flatten
-- the per-locale arrays into a single set.
local function build_invisible_set()
  local result = {}
  for _, codepoints in pairs(data.invisible) do
    for _, codepoint in ipairs(codepoints) do
      result[codepoint] = true
    end
  end
  return result
end

-- Decode a single UTF-8 code point starting at 1-indexed byte `index`.
-- Returns (codepoint, byte_length), or (nil, 1) if the sequence is invalid.
local function decode_utf8(text, index)
  local b1 = text:byte(index)
  if b1 == nil then
    return nil, 0
  end
  if b1 < 0x80 then
    return b1, 1
  end
  if b1 >= 0xc2 and b1 <= 0xdf then
    local b2 = text:byte(index + 1)
    if b2 ~= nil and b2 >= 0x80 and b2 <= 0xbf then
      return (b1 - 0xc0) * 64 + (b2 - 0x80), 2
    end
  elseif b1 >= 0xe0 and b1 <= 0xef then
    local b2, b3 = text:byte(index + 1, index + 2)
    if b2 ~= nil and b3 ~= nil and b2 >= 0x80 and b2 <= 0xbf and b3 >= 0x80 and b3 <= 0xbf then
      return (b1 - 0xe0) * 4096 + (b2 - 0x80) * 64 + (b3 - 0x80), 3
    end
  elseif b1 >= 0xf0 and b1 <= 0xf4 then
    local b2, b3, b4 = text:byte(index + 1, index + 3)
    if
      b2 ~= nil
      and b3 ~= nil
      and b4 ~= nil
      and b2 >= 0x80
      and b2 <= 0xbf
      and b3 >= 0x80
      and b3 <= 0xbf
      and b4 >= 0x80
      and b4 <= 0xbf
    then
      return (b1 - 0xf0) * 262144 + (b2 - 0x80) * 4096 + (b3 - 0x80) * 64 + (b4 - 0x80), 4
    end
  end
  return nil, 1
end

-- Escape a single-byte character for use inside a Lua pattern character class `[...]`.
local function escape_char_class_byte(byte)
  local ch = string.char(byte)
  if ch == "%" or ch == "]" or ch == "-" or ch == "^" then
    return "%" .. ch
  end
  return ch
end

-- Build a set of user-allowed code points from the allowed_characters option.
local function build_allowed_set(allowed_characters)
  local result = {}
  for char, allowed in pairs(allowed_characters or {}) do
    if allowed and type(char) == "string" and char ~= "" then
      local codepoint, length = decode_utf8(char, 1)
      if codepoint ~= nil and length == #char then
        result[codepoint] = true
      end
    end
  end
  return result
end

-- Check if a code point is basic ASCII (tab, newline, CR, or 0x20-0x7e).
-- Mirrors VS Code's isBasicASCII().
local function is_basic_ascii(codepoint)
  return codepoint == 9 or codepoint == 10 or codepoint == 13 or (codepoint >= 0x20 and codepoint <= 0x7e)
end

-- Check if a code point is a word character in ASCII terms (letter, digit, underscore).
-- Used for word-context detection.
local function is_ascii_word(codepoint)
  return codepoint == 0x5f
    or (codepoint >= 0x30 and codepoint <= 0x39)
    or (codepoint >= 0x41 and codepoint <= 0x5a)
    or (codepoint >= 0x61 and codepoint <= 0x7a)
end

-- Determine if a code point is part of a "word" for word-context analysis.
-- A code point is word-like if it maps to an ASCII word char via ambiguous table,
-- or is itself an ASCII word char, or is a non-ASCII non-invisible character.
local function is_word_codepoint(codepoint, state)
  local primary = state.ambiguous[codepoint]
  if primary ~= nil then
    return is_ascii_word(primary)
  end
  return is_ascii_word(codepoint) or (codepoint > 0x7f and not state.invisible[codepoint])
end

-- Determine whether to skip highlighting based on word context.
-- This mirrors VS Code's logic: if the word contains no basic ASCII characters
-- AND contains at least one non-confusable non-basic-ASCII character,
-- the character is considered part of a "normal" non-ASCII word and is not highlighted.
-- For example, Greek "λογος" won't highlight the omicron, but "xοx" will.
local function should_skip_word_context(line, from_col, to_col, codepoint, state)
  if not is_word_codepoint(codepoint, state) then
    return false
  end

  local has_basic_ascii = is_basic_ascii(codepoint)
  if has_basic_ascii then
    return false
  end
  local has_non_confusable_non_basic_ascii = state.ambiguous[codepoint] == nil and not state.invisible[codepoint]

  -- Scan left from the matched character until the start of the surrounding word.
  local index = from_col - 1
  while index >= 1 do
    while index > 1 do
      local byte = line:byte(index)
      if byte < 0x80 or byte >= 0xc0 then
        break
      end
      index = index - 1
    end

    local cp = decode_utf8(line, index)
    if cp == nil or not is_word_codepoint(cp, state) then
      break
    end
    if is_basic_ascii(cp) then
      return false
    end
    if state.ambiguous[cp] == nil and not state.invisible[cp] then
      has_non_confusable_non_basic_ascii = true
    end
    index = index - 1
  end

  -- Scan right from the matched character until the end of the surrounding word.
  index = to_col + 1
  local line_len = #line
  while index <= line_len do
    local cp, len = decode_utf8(line, index)
    if cp == nil or not is_word_codepoint(cp, state) then
      break
    end
    if is_basic_ascii(cp) then
      return false
    end
    if state.ambiguous[cp] == nil and not state.invisible[cp] then
      has_non_confusable_non_basic_ascii = true
    end
    index = index + len
  end

  return has_non_confusable_non_basic_ascii
end

-- Check if a position is inside a comment using Tree-sitter captures.
-- Mirrors VS Code's includeComments option (default: false in trusted workspace).
local function is_comment(bufnr, row, col)
  local ok, captures
  if vim.treesitter.get_captures then
    ok, captures = pcall(vim.treesitter.get_captures, bufnr, { row, col })
  else
    ok, captures = pcall(vim.treesitter.get_captures_at_pos, bufnr, row, col)
  end
  if not ok or type(captures) ~= "table" then
    return false
  end
  for _, capture in ipairs(captures) do
    if capture.capture and capture.capture:find("comment", 1, true) ~= nil then
      return true
    end
  end
  return false
end

-- Build the internal state (ambiguous map, invisible set, allowed set, target set,
-- and compact Lua patterns) from the resolved options.
-- Called once per highlighter() invocation.
local function build_state(options)
  local ambiguous = options.ambiguous_characters and build_ambiguous_map(options.allowed_locales) or {}
  local invisible = options.invisible_characters and build_invisible_set() or {}
  local allowed = build_allowed_set(options.allowed_characters)
  local target = {}
  local ascii_targets = {}
  local has_multibyte = false

  local function register_target(codepoint)
    if target[codepoint] then
      return
    end
    target[codepoint] = true
    if codepoint < 0x80 then
      table.insert(ascii_targets, codepoint)
    else
      has_multibyte = true
    end
  end

  for codepoint in pairs(invisible) do
    if not allowed[codepoint] and codepoint ~= 0x20 and codepoint ~= 0x0a and codepoint ~= 0x09 then
      register_target(codepoint)
    end
  end
  for codepoint in pairs(ambiguous) do
    if not allowed[codepoint] then
      register_target(codepoint)
    end
  end

  -- Instead of passing thousands of single-character patterns to mini.hipatterns
  -- (which schedules one full pass per pattern), match at most two compact Lua
  -- patterns and filter candidates in O(1) via `target[codepoint]`.
  local patterns = {}
  if #ascii_targets > 0 then
    table.sort(ascii_targets)
    local class_parts = {}
    for _, byte in ipairs(ascii_targets) do
      table.insert(class_parts, escape_char_class_byte(byte))
    end
    table.insert(patterns, "[" .. table.concat(class_parts) .. "]")
  end
  if has_multibyte then
    table.insert(patterns, "[\194-\244][\128-\191]+")
  end

  return {
    ambiguous = ambiguous,
    invisible = invisible,
    allowed = allowed,
    target = target,
    patterns = patterns,
  }
end

-- Public API: returns a mini.hipatterns highlighter table.
-- The group callback applies the same decision logic as VS Code's
-- CodePointHighlighter.shouldHighlightNonBasicASCII():
--   1. Decode matched UTF-8 character and skip immediately if not a target.
--   2. Skip if inside a comment (when include_comments=false).
--   3. Skip word-context heuristic (pure non-ASCII words).
--   4. Highlight if invisible or ambiguous.
function M.highlighter(options)
  options = vim.tbl_deep_extend("force", default_options, options or {})
  local state = build_state(options)

  return {
    pattern = state.patterns,
    group = function(bufnr, match, match_data)
      local codepoint, length = decode_utf8(match, 1)
      if codepoint == nil or length ~= #match or not state.target[codepoint] then
        return nil
      end

      if not options.include_comments and is_comment(bufnr, match_data.line - 1, match_data.from_col - 1) then
        return nil
      end

      if is_word_codepoint(codepoint, state) then
        local line = vim.api.nvim_buf_get_lines(bufnr, match_data.line - 1, match_data.line, false)[1] or ""
        if should_skip_word_context(line, match_data.from_col, match_data.to_col, codepoint, state) then
          return nil
        end
      end

      return "UnicodeHighlight"
    end,
  }
end

return M
