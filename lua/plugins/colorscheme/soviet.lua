---@type LazyPluginSpec
local M = {
  "rezniqov/soviet.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "soviet-dark"
end

return M
