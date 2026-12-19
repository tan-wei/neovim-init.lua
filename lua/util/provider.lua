---@type table<string, fun(...: any): any>
local M = {}

M.executable_exist = function(executable)
  return vim.fn.executable(executable) == 1
end

M.image_protocol_support = function()
  return require("util.client").supports_image_protocol()
end

M.kitty_graphics_support = function()
  return require("util.client").supports_kitty_graphics()
end

return M
