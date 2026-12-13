---@class ColorschemeRegistry
local M = {}

local colorschemes = {}

---@param names string|string[]
function M.register(names)
  if type(names) == "table" then
    for index = 1, #names do
      colorschemes[#colorschemes + 1] = names[index]
    end
  elseif type(names) == "string" then
    colorschemes[#colorschemes + 1] = names
  end
end

---@return string[]
function M.all()
  return colorschemes
end

---@return string[]
function M.sync_global()
  vim.g.available_colorschemes = colorschemes
  return colorschemes
end

return M
