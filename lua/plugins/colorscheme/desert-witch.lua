---@type LazyPluginSpec
local M = {
  "trickyni/desert-witch.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "desert-witch"
end

return M
