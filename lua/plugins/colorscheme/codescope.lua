---@type LazyPluginSpec
local M = {
  "srt0/codescope.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "codescope"
end

M.config = function()
  require("codescope").setup()
end

return M
