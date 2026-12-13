---@type LazyPluginSpec
local M = {
  "kvrohit/rasmus.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "rasmus"
end

return M
