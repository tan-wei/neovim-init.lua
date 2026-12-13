---@type LazyPluginSpec
local M = {
  "dgox16/oldworld.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "oldworld"
end

return M
