---@type LazyPluginSpec
local M = {
  "josstei/voidpulse.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "voidpulse"
end

M.config = function()
  require("voidpulse").setup()
end

return M
