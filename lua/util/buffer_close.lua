local M = {}

local os_util = require "util.os"

---@param path string
---@return string
local function canonical_path(path)
  local resolved = vim.uv.fs_realpath(path) or vim.fn.fnamemodify(path, ":p")
  local norm = vim.fs.normalize(resolved):gsub("/+$", "")
  if os_util.is_windows() then
    norm = norm:lower()
  end
  return norm
end

---@param path string
---@param dir string
---@return boolean
local function is_inside_dir(path, dir)
  if dir == "" then
    return true
  end
  if path == dir then
    return true
  end
  return vim.startswith(path, dir .. "/")
end

---@param bufnr integer
---@return boolean
function M.is_pinned(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false
  end
  local ok, val = pcall(vim.api.nvim_buf_get_var, bufnr, "ignore_early_retirement")
  if ok and val then
    return true
  end
  if package.loaded["bufferline.groups"] then
    return require("bufferline.groups")._is_pinned { id = bufnr } == true
  end
  return false
end

---@param bufnr integer
---@return boolean new_state
function M.toggle_pin(bufnr)
  local new_state = not M.is_pinned(bufnr)
  vim.api.nvim_buf_set_var(bufnr, "ignore_early_retirement", new_state)

  if package.loaded["bufferline.groups"] then
    local groups = require "bufferline.groups"
    local element = { id = bufnr }
    local is_bl_pinned = groups._is_pinned(element)
    if new_state and not is_bl_pinned then
      groups.add_element("pinned", element)
    elseif not new_state and is_bl_pinned then
      groups.remove_element("pinned", element)
    end
    if package.loaded["bufferline.ui"] then
      require("bufferline.ui").refresh()
    end
  end

  local name = vim.fs.basename(vim.api.nvim_buf_get_name(bufnr))
  vim.notify((new_state and "Pinned " or "Unpinned ") .. (name ~= "" and name or ("buf " .. bufnr)))
  return new_state
end

---@return integer[]
local function ordered_listed_buffers()
  local seen = {}
  local ordered = {}

  -- Prefer bufferline's visual left-to-right order when loaded.
  if package.loaded["bufferline"] then
    local ok, res = pcall(require("bufferline").get_elements)
    if ok and type(res) == "table" and type(res.elements) == "table" then
      for _, el in ipairs(res.elements) do
        local b = el.id
        if b and vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted and vim.bo[b].buftype == "" and not seen[b] then
          seen[b] = true
          table.insert(ordered, b)
        end
      end
    end
  end

  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted and vim.bo[b].buftype == "" and not seen[b] then
      seen[b] = true
      table.insert(ordered, b)
    end
  end

  return ordered
end

---@return table<integer, boolean>
local function visible_buffers()
  local visible = {}
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(win) then
      visible[vim.api.nvim_win_get_buf(win)] = true
    end
  end
  return visible
end

---@param bufnr integer
---@param opts? { respect_pin?: boolean, allow_modified?: boolean }
---@return boolean
local function can_batch_close(bufnr, opts)
  opts = opts or {}
  if not vim.api.nvim_buf_is_valid(bufnr) or not vim.bo[bufnr].buflisted or vim.bo[bufnr].buftype ~= "" then
    return false
  end
  if opts.respect_pin ~= false and M.is_pinned(bufnr) then
    return false
  end
  if not opts.allow_modified and vim.bo[bufnr].modified then
    return false
  end
  return true
end

---@param bufs integer[]
---@param label string
---@param opts? { force?: boolean }
---@return integer closed
local function close_list(bufs, label, opts)
  opts = opts or {}
  local ok_snacks, snacks = pcall(require, "snacks")
  local bufdelete = ok_snacks and snacks.bufdelete or nil
  local closed = 0

  for _, b in ipairs(bufs) do
    if vim.api.nvim_buf_is_valid(b) then
      local ok
      if bufdelete then
        ok = pcall(bufdelete.delete, { buf = b, force = opts.force == true })
      else
        ok = pcall(vim.api.nvim_buf_delete, b, { force = opts.force == true })
      end
      if ok and (not vim.api.nvim_buf_is_valid(b) or not vim.bo[b].buflisted) then
        closed = closed + 1
      end
    end
  end

  if closed > 0 then
    vim.notify(("%s: closed %d buffer%s"):format(label, closed, closed == 1 and "" or "s"))
  else
    vim.notify(label .. ": no matching buffers to close", vim.log.levels.INFO)
  end

  return closed
end

---@param anchor_buf? integer
---@return integer[]
function M.collect_others(anchor_buf)
  local anchor = anchor_buf or vim.api.nvim_get_current_buf()
  local ret = {}
  for _, b in ipairs(ordered_listed_buffers()) do
    if b ~= anchor and can_batch_close(b) then
      table.insert(ret, b)
    end
  end
  return ret
end

---@param anchor_buf? integer
---@return integer[]
function M.collect_left(anchor_buf)
  local anchor = anchor_buf or vim.api.nvim_get_current_buf()
  local ret = {}
  for _, b in ipairs(ordered_listed_buffers()) do
    if b == anchor then
      break
    end
    if can_batch_close(b) then
      table.insert(ret, b)
    end
  end
  return ret
end

---@param anchor_buf? integer
---@return integer[]
function M.collect_right(anchor_buf)
  local anchor = anchor_buf or vim.api.nvim_get_current_buf()
  local ret = {}
  local seen_anchor = false
  for _, b in ipairs(ordered_listed_buffers()) do
    if seen_anchor and can_batch_close(b) then
      table.insert(ret, b)
    elseif b == anchor then
      seen_anchor = true
    end
  end
  return ret
end

---@param cwd? string
---@return integer[]
function M.collect_outside_cwd(cwd)
  local root = canonical_path(cwd or vim.fn.getcwd())
  local ret = {}
  for _, b in ipairs(ordered_listed_buffers()) do
    local name = vim.api.nvim_buf_get_name(b)
    if name ~= "" and can_batch_close(b) then
      local buf_path = canonical_path(name)
      if not is_inside_dir(buf_path, root) then
        table.insert(ret, b)
      end
    end
  end
  return ret
end

---@return integer[]
function M.collect_saved()
  local ret = {}
  for _, b in ipairs(ordered_listed_buffers()) do
    if can_batch_close(b) and not vim.bo[b].modified then
      table.insert(ret, b)
    end
  end
  return ret
end

---@return integer[]
function M.collect_hidden()
  local vis = visible_buffers()
  local ret = {}
  for _, b in ipairs(ordered_listed_buffers()) do
    if not vis[b] and can_batch_close(b) then
      table.insert(ret, b)
    end
  end
  return ret
end

---@return integer[]
function M.collect_unnamed()
  local ret = {}
  for _, b in ipairs(ordered_listed_buffers()) do
    if vim.api.nvim_buf_get_name(b) == "" and can_batch_close(b) then
      table.insert(ret, b)
    end
  end
  return ret
end

---@return integer[]
function M.collect_unpinned()
  local ret = {}
  for _, b in ipairs(ordered_listed_buffers()) do
    if can_batch_close(b) then
      table.insert(ret, b)
    end
  end
  return ret
end

function M.close_others(anchor_buf)
  return close_list(M.collect_others(anchor_buf), "Close Others")
end

function M.close_left(anchor_buf)
  return close_list(M.collect_left(anchor_buf), "Close to the Left")
end

function M.close_right(anchor_buf)
  return close_list(M.collect_right(anchor_buf), "Close to the Right")
end

function M.close_outside_cwd(cwd)
  return close_list(M.collect_outside_cwd(cwd), "Close Outside CWD")
end

function M.close_saved()
  return close_list(M.collect_saved(), "Close Saved")
end

function M.close_hidden()
  return close_list(M.collect_hidden(), "Close Hidden")
end

function M.close_unnamed()
  return close_list(M.collect_unnamed(), "Close Unnamed")
end

function M.close_unpinned()
  return close_list(M.collect_unpinned(), "Close Unpinned")
end

function M.pick_close_by_directory()
  local root = canonical_path(vim.fn.getcwd())
  ---@type table<string, { dir: string, label: string, outside: boolean, bufs: integer[] }>
  local groups = {}

  for _, b in ipairs(ordered_listed_buffers()) do
    local name = vim.api.nvim_buf_get_name(b)
    if name ~= "" and can_batch_close(b) then
      local dir = vim.fs.normalize(vim.fn.fnamemodify(name, ":p:h"))
      local canon = canonical_path(dir)
      if not groups[canon] then
        local outside = not is_inside_dir(canon, root)
        local display = vim.fn.fnamemodify(dir, ":~")
        groups[canon] = {
          dir = dir,
          label = outside and ("[outside] " .. display) or display,
          outside = outside,
          bufs = {},
        }
      end
      table.insert(groups[canon].bufs, b)
    end
  end

  local entries = vim.tbl_values(groups)
  if #entries == 0 then
    vim.notify("No closable named buffers", vim.log.levels.INFO)
    return
  end

  table.sort(entries, function(a, b)
    if a.outside ~= b.outside then
      return a.outside
    end
    if #a.bufs ~= #b.bufs then
      return #a.bufs > #b.bufs
    end
    return a.label < b.label
  end)

  vim.ui.select(entries, {
    prompt = "Close buffers by directory:",
    format_item = function(item)
      return ("%s (%d)"):format(item.label, #item.bufs)
    end,
  }, function(choice)
    if choice then
      close_list(choice.bufs, "Close " .. choice.label)
    end
  end)
end

function M.pick_close_by_filetype()
  ---@type table<string, { ft: string, bufs: integer[] }>
  local groups = {}

  for _, b in ipairs(ordered_listed_buffers()) do
    if can_batch_close(b) then
      local ft = vim.bo[b].filetype
      if ft == "" then
        ft = "(no filetype)"
      end
      groups[ft] = groups[ft] or { ft = ft, bufs = {} }
      table.insert(groups[ft].bufs, b)
    end
  end

  local entries = vim.tbl_values(groups)
  if #entries == 0 then
    vim.notify("No closable buffers", vim.log.levels.INFO)
    return
  end

  table.sort(entries, function(a, b)
    if #a.bufs ~= #b.bufs then
      return #a.bufs > #b.bufs
    end
    return a.ft < b.ft
  end)

  vim.ui.select(entries, {
    prompt = "Close buffers by filetype:",
    format_item = function(item)
      return ("%s (%d)"):format(item.ft, #item.bufs)
    end,
  }, function(choice)
    if choice then
      close_list(choice.bufs, "Close filetype " .. choice.ft)
    end
  end)
end

--- Unified keyboard batch-close menu (`:BufCloseMenu` / `<leader>bx`).
---@param anchor_buf? integer
function M.open_menu(anchor_buf)
  local anchor = anchor_buf or vim.api.nvim_get_current_buf()
  local outside = M.collect_outside_cwd()
  local others = M.collect_others(anchor)
  local left = M.collect_left(anchor)
  local right = M.collect_right(anchor)
  local saved = M.collect_saved()
  local hidden = M.collect_hidden()
  local unnamed = M.collect_unnamed()
  local unpinned = M.collect_unpinned()

  local actions = {}
  local function add_batch(icon, label, bufs, run)
    if #bufs > 0 then
      table.insert(actions, {
        label = ("%s %s (%d)"):format(icon, label, #bufs),
        run = run,
      })
    end
  end

  add_batch("󰌑", "Close Outside CWD", outside, function()
    close_list(outside, "Close Outside CWD")
  end)
  add_batch("󰆓", "Close Others", others, function()
    close_list(others, "Close Others")
  end)
  add_batch("󰁍", "Close to the Left", left, function()
    close_list(left, "Close to the Left")
  end)
  add_batch("󰁔", "Close to the Right", right, function()
    close_list(right, "Close to the Right")
  end)
  add_batch("󰄬", "Close Saved (Unmodified)", saved, function()
    close_list(saved, "Close Saved")
  end)
  add_batch("󰈉", "Close Hidden (Not Visible)", hidden, function()
    close_list(hidden, "Close Hidden")
  end)
  add_batch("󰈤", "Close Unnamed / Empty", unnamed, function()
    close_list(unnamed, "Close Unnamed")
  end)
  add_batch("󰐄", "Close Unpinned", unpinned, function()
    close_list(unpinned, "Close Unpinned")
  end)

  table.insert(actions, {
    label = "󰉋 Close by Directory…",
    run = M.pick_close_by_directory,
  })
  table.insert(actions, {
    label = "󰈙 Close by Filetype…",
    run = M.pick_close_by_filetype,
  })
  table.insert(actions, {
    label = "󰍉 Multi-Select Close (FzfLua: <Tab> + <C-x>)…",
    run = function()
      vim.cmd "FzfLua buffers"
    end,
  })

  vim.ui.select(actions, {
    prompt = "Batch Close Buffers (pinned & modified preserved):",
    format_item = function(item)
      return item.label
    end,
  }, function(choice)
    if choice and choice.run then
      choice.run()
    end
  end)
end

--- VSCode-style right-click context menu targeting a specific bufferline tab.
---@param bufnr integer
function M.tab_context_menu(bufnr)
  if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end

  local name = vim.api.nvim_buf_get_name(bufnr)
  local title = name ~= "" and vim.fs.basename(name) or ("[No Name #" .. bufnr .. "]")
  local pinned = M.is_pinned(bufnr)

  local others = M.collect_others(bufnr)
  local left = M.collect_left(bufnr)
  local right = M.collect_right(bufnr)
  local outside = M.collect_outside_cwd()
  local saved = M.collect_saved()
  local hidden = M.collect_hidden()

  local actions = {
    {
      label = "󰅖 Close",
      run = function()
        vim.cmd("BdeleteOrClose " .. bufnr)
      end,
    },
  }

  local function add_if_any(icon, label, bufs, run)
    if #bufs > 0 then
      table.insert(actions, {
        label = ("%s %s (%d)"):format(icon, label, #bufs),
        run = run,
      })
    end
  end

  add_if_any("󰆓", "Close Others", others, function()
    close_list(others, "Close Others")
  end)
  add_if_any("󰁍", "Close to the Left", left, function()
    close_list(left, "Close to the Left")
  end)
  add_if_any("󰁔", "Close to the Right", right, function()
    close_list(right, "Close to the Right")
  end)
  add_if_any("󰌑", "Close Outside CWD", outside, function()
    close_list(outside, "Close Outside CWD")
  end)
  add_if_any("󰄬", "Close Saved", saved, function()
    close_list(saved, "Close Saved")
  end)
  add_if_any("󰈉", "Close Hidden", hidden, function()
    close_list(hidden, "Close Hidden")
  end)

  table.insert(actions, {
    label = pinned and "󰐄 Unpin Tab" or "󰐃 Pin Tab",
    run = function()
      M.toggle_pin(bufnr)
    end,
  })

  if name ~= "" then
    table.insert(actions, {
      label = "󰆏 Copy Relative Path",
      run = function()
        local rel = vim.fn.fnamemodify(name, ":.")
        vim.fn.setreg("+", rel)
        vim.notify("Copied path: " .. rel)
      end,
    })
    table.insert(actions, {
      label = "󰆏 Copy Full Path",
      run = function()
        vim.fn.setreg("+", name)
        vim.notify("Copied path: " .. name)
      end,
    })
  end

  table.insert(actions, {
    label = "󰍉 More Batch Close Options…",
    run = function()
      M.open_menu(bufnr)
    end,
  })

  vim.ui.select(actions, {
    prompt = ("Tab Actions — %s:"):format(title),
    format_item = function(item)
      return item.label
    end,
  }, function(choice)
    if choice and choice.run then
      choice.run()
    end
  end)
end

return M
