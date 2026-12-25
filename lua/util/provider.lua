local M = {}

---@param executable? string
---@return boolean
M.executable_exist = function(executable)
  if type(executable) ~= "string" or executable == "" then
    return false
  end
  return vim.fn.executable(executable) == 1
end

---@param executable? string
---@return string?
M.executable_path = function(executable)
  if not M.executable_exist(executable) then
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

M.image_protocol_support = function()
  return require("util.client").supports_image_protocol()
end

M.kitty_graphics_support = function()
  return require("util.client").supports_kitty_graphics()
end

return M
