---@type LazyPluginSpec
local M = {
  "takeshid/plum.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "plum"
end

M.opts = {
  variant = "dark",
}

return M
