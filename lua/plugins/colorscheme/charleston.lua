---@type LazyPluginSpec
local M = {
  "RomanAverin/charleston.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "charleston"
end

M.config = true

return M
