---@type LazyPluginSpec
local M = {
  "bytebeast/kissaten.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "kissaten-afternoon",
    "kissaten-evening",
    "kissaten-midnight",
    "kissaten-graveyard",
  }
end

return M
