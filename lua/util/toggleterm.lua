local M = {}

local function get_sorted_terms()
  local terms = require "toggleterm.terminal"
  local all = terms.get_all()
  table.sort(all, function(a, b)
    return a.id < b.id
  end)
  return all
end

local function get_focused_term()
  local terms = require "toggleterm.terminal"
  local focused_id = terms.get_focused_id()
  if focused_id then
    return terms.get(focused_id)
  end
  local _, identified = terms.identify()
  return identified
end

local function close_open_floats(exclude_id)
  local closed = nil
  for _, term in ipairs(get_sorted_terms()) do
    if term.id ~= exclude_id and term:is_open() and term:is_float() then
      closed = closed or term
      term:close()
    end
  end
  return closed
end

local function activate_term(term)
  if not term then
    return
  end
  if term:is_float() then
    close_open_floats(term.id)
  end
  if term:is_open() then
    term:focus()
  else
    term:open()
  end
  vim.schedule(function()
    if term:is_open() and term.bufnr and vim.api.nvim_get_current_buf() == term.bufnr then
      vim.cmd "startinsert"
    end
  end)
end

---@param count integer?
function M.toggle(count)
  local n = (type(count) == "number" and count > 0) and count or nil
  require("toggleterm").toggle(n)
end

function M.new_tagged()
  local focused = get_focused_term()
  local direction = focused and focused.direction or "float"
  local prev_float = close_open_floats()

  vim.ui.input({ prompt = "Terminal tag (optional): " }, function(name)
    if name == nil then
      if prev_float then
        activate_term(prev_float)
      end
      return
    end
    local trimmed = vim.trim(name)
    require("toggleterm").new(nil, nil, direction, trimmed ~= "" and trimmed or nil)
  end)
end

---@param step integer 1 for next, -1 for previous
function M.cycle(step)
  local all = get_sorted_terms()
  if #all == 0 then
    vim.notify("No toggleterms are open yet", vim.log.levels.INFO)
    return
  end
  if #all == 1 then
    activate_term(all[1])
    vim.notify("Only 1 terminal active", vim.log.levels.INFO)
    return
  end

  local current = get_focused_term()
  local idx = 1
  if current then
    for i, term in ipairs(all) do
      if term.id == current.id then
        idx = i
        break
      end
    end
  end

  local next_idx = ((idx - 1 + step) % #all) + 1
  local target = all[next_idx]

  if current and current.id ~= target.id and current:is_open() then
    if current:is_float() or (current:is_split() and not target:is_open()) then
      current:close()
    end
  end

  activate_term(target)
end

function M.select()
  local all = get_sorted_terms()
  if #all == 0 then
    vim.notify("No toggleterms are open yet", vim.log.levels.INFO)
    return
  end

  local focused = get_focused_term()
  local focused_id = focused and focused.id or nil
  local prev_float = close_open_floats()

  vim.ui.select(all, {
    prompt = "Select terminal: ",
    format_item = function(term)
      local state = (focused_id == term.id) and "current" or (term:is_open() and "open" or "hidden")
      return string.format("%d: %s [%s]", term.id, term:_display_name(), state)
    end,
  }, function(choice)
    if not choice then
      if prev_float then
        activate_term(prev_float)
      end
      return
    end
    activate_term(choice)
  end)
end

local function rename_term(term, was_float)
  vim.ui.input({
    prompt = "Rename terminal tag: ",
    default = term.display_name or "",
  }, function(name)
    if name ~= nil then
      local trimmed = vim.trim(name)
      term.display_name = trimmed ~= "" and trimmed or nil
    end
    if was_float then
      activate_term(term)
    else
      vim.cmd "redrawstatus"
    end
  end)
end

function M.rename()
  local focused = get_focused_term()
  if focused then
    local was_float = focused:is_open() and focused:is_float()
    if was_float then
      focused:close()
    end
    rename_term(focused, was_float)
    return
  end

  local all = get_sorted_terms()
  if #all == 0 then
    vim.notify("No toggleterms are open yet", vim.log.levels.INFO)
    return
  end
  if #all == 1 then
    rename_term(all[1], false)
    return
  end

  vim.ui.select(all, {
    prompt = "Select terminal to rename: ",
    format_item = function(term)
      return string.format("%d: %s", term.id, term:_display_name())
    end,
  }, function(choice)
    if not choice then
      return
    end
    local was_float = choice:is_open() and choice:is_float()
    if was_float then
      choice:close()
    end
    rename_term(choice, was_float)
  end)
end

return M
