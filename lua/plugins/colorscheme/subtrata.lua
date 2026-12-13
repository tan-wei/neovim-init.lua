---@type LazyPluginSpec
local M = {
  "kvrohit/substrata.nvim",
  lazy = true,
}

M.init = function()
  vim.g.onedark_termcolors = 256

  require("util.colorschemes").register "substrata"
end

return M
