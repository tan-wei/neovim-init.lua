---@type LazyPluginSpec
local M = {
  "rockyzhang24/arctic.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "arctic"
end

return M
