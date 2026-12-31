local M = {}

local function normalize_lhs(lhs)
  if type(lhs) ~= "string" or lhs == "" then
    return lhs or ""
  end
  local ok, raw = pcall(vim.keycode, lhs)
  return ok and raw or lhs
end

local function key(mode, lhs)
  return table.concat({ mode, normalize_lhs(lhs) }, "\0")
end

local OVERRIDES = {
  [key("n", "<C-h>")] = "Move left",
  [key("n", "<C-j>")] = "Move down one line",
  [key("n", "<C-l>")] = "Redraw screen / clear search highlight",
  [key("n", "<C-n>")] = "Move down one line",
  [key("n", "<C-p>")] = "Move up one line",
  [key("i", "<C-n>")] = "Insert/select completion next",
  [key("s", "<C-n>")] = "Insert/select completion next",
  [key("i", "<C-p>")] = "Insert/select completion previous",
  [key("s", "<C-p>")] = "Insert/select completion previous",
  [key("n", "<S-h>")] = "H/L line motions",
  [key("n", "<S-l>")] = "H/L line motions",
  [key("n", "<C-w>z")] = "Close preview window",
  [key("n", "<C-w>_")] = "Set current window height to highest possible",
  [key("n", "<C-w>|")] = "Set current window width to widest possible",
  [key("n", "<C-w>=")] = "Make all windows equally high and wide",
  [key("n", "gD")] = "Goto global declaration",
  [key("n", "gd")] = "Goto local declaration",
  [key("n", "gI")] = "Insert text in column 1",
  [key("n", "gr")] = "Virtual replace with {char}",
  [key("n", "gc")] = "Toggle comment (operator)",
  [key("x", "gc")] = "Toggle comment (visual)",
  [key("n", "gcc")] = "Toggle comment on current line",
  [key("n", "gm")] = "Move to middle of screen line",
  [key("n", "gs")] = "Sleep for N seconds",
  [key("v", "<")] = "Indent left",
  [key("v", ">")] = "Indent right",
  [key("v", "p")] = "Visual paste",
  [key("n", "K")] = "Run keywordprg / help for word under cursor",
  [key("n", "m")] = "Set mark {a-zA-Z}",
  [key("x", "J")] = "Join / move in visual block",
  [key("x", "K")] = "Move in visual block",
  [key("x", "S")] = "Substitute selected lines",
  [key("n", "n")] = "Repeat last search forward",
  [key("n", "N")] = "Repeat last search backward",
  [key("n", "*")] = "Search forward for word under cursor",
  [key("n", "#")] = "Search backward for word under cursor",
  [key("n", "g*")] = "Search forward for partial word under cursor",
  [key("n", "g#")] = "Search backward for partial word under cursor",
  [key("n", "f")] = "Find next character on line",
  [key("x", "f")] = "Find next character on line",
  [key("o", "f")] = "Find next character on line",
  [key("n", "F")] = "Find previous character on line",
  [key("x", "F")] = "Find previous character on line",
  [key("o", "F")] = "Find previous character on line",
  [key("n", "t")] = "Till next character on line",
  [key("x", "t")] = "Till next character on line",
  [key("o", "t")] = "Till next character on line",
  [key("n", "T")] = "Till previous character on line",
  [key("x", "T")] = "Till previous character on line",
  [key("o", "T")] = "Till previous character on line",
  [key("n", "y")] = "Yank",
  [key("x", "y")] = "Yank",
  [key("n", "p")] = "Put after cursor",
  [key("n", "P")] = "Put before cursor",
  [key("n", "gp")] = "Put after and leave cursor after text",
  [key("n", "]p")] = "Indent-aware put after",
  [key("n", "[p")] = "Indent-aware put before",
  [key("n", "]P")] = "Indent-aware put after",
  [key("n", "[P")] = "Indent-aware put before",
  [key("n", "[q")] = "Previous quickfix item (:cprevious)",
  [key("n", "]q")] = "Next quickfix item (:cnext)",
  [key("n", "[l")] = "Previous location-list item (:lprevious)",
  [key("n", "]l")] = "Next location-list item (:lnext)",
  [key("n", "ga")] = "Show ASCII value / character info",
  [key("n", "gx")] = "Open filepath/URL/documentLink under cursor",
  [key("x", "gx")] = "Open selected text using system handler",
  [key("n", "<C-a>")] = "Increment number",
  [key("n", "<C-x>")] = "Decrement number",
  [key("n", "g<C-a>")] = "Increment with g-motion semantics",
  [key("n", "g<C-x>")] = "Decrement with g-motion semantics",
  [key("v", "<C-a>")] = "Increment selection",
  [key("v", "<C-x>")] = "Decrement selection",
  [key("v", "g<C-a>")] = "Increment selection sequentially",
  [key("v", "g<C-x>")] = "Decrement selection sequentially",
  [key("n", "-")] = "Open parent directory (nvim-dir)",
  [key("n", "zm")] = "Fold more",
  [key("n", "zM")] = "Close all folds",
  [key("n", "zr")] = "Reduce folding",
  [key("n", "zR")] = "Open all folds",
  [key("n", "<tab>")] = "Jump list forward (<C-i>)",
  [key("n", "zC")] = "Close folds recursively",
}

function M.key(mode, lhs)
  return key(mode, lhs)
end

function M.get(mode, lhs)
  local value = OVERRIDES[key(mode, lhs)]
  if not value then
    error(string.format("Unknown builtin keymap override: mode=%q lhs=%q", tostring(mode), tostring(lhs)), 2)
  end
  return value
end

function M.all()
  return vim.deepcopy(OVERRIDES)
end

return M
