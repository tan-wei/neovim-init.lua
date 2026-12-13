---@type LazyPluginSpec
local M = {
  "kvrohit/substrata.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "substrata"
end

return M
