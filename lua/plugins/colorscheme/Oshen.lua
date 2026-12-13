---@type LazyPluginSpec
local M = {
  "54L1M/Oshen.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "oshen-night"
end

M.config = function()
  require("oshen").setup {
    transparent = false,
  }
end

return M
