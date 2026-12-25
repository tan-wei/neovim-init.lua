local M = {}

---@type table<string, boolean>
local tracked_executables = {}

---@param executable? string
local function record_executable(executable)
  if type(executable) == "string" and executable ~= "" then
    tracked_executables[executable] = true
  end
end

---@param executable? string
---@param opts? { track?: boolean }
---@return boolean
M.executable_exist = function(executable, opts)
  if type(executable) ~= "string" or executable == "" then
    return false
  end
  if not opts or opts.track ~= false then
    record_executable(executable)
  end
  return vim.fn.executable(executable) == 1
end

---@param executable? string
---@param opts? { track?: boolean }
---@return string?
M.executable_path = function(executable, opts)
  if not M.executable_exist(executable, opts) then
    return nil
  end
  local path = vim.fn.exepath(executable)
  return path ~= "" and path or nil
end

---@param candidates string[]
---@return string?
M.first_executable = function(candidates)
  for _, bin in ipairs(candidates) do
    if M.executable_exist(bin) then
      return bin
    end
  end
  return nil
end

--- Return a sorted list of all executables probed through `util.provider` in
--- the current Neovim session.
---@return string[]
M.tracked_executables = function()
  local list = vim.tbl_keys(tracked_executables)
  table.sort(list)
  return list
end

M.image_protocol_support = function()
  return require("util.client").supports_image_protocol()
end

M.kitty_graphics_support = function()
  return require("util.client").supports_kitty_graphics()
end

return M
