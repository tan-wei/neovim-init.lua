---@type LazyPluginSpec
local M = {
  "roobert/nightshift.nvim",
  dependencies = {
    "rktjmp/lush.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nightshift"
end

return M
