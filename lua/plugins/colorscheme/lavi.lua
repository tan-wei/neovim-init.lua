---@type LazyPluginSpec
local M = {
  "b0o/lavi",
  dependencies = {
    "rktjmp/lush.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "lavi"
end

return M
