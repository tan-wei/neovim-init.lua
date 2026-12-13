---@type LazyPluginSpec
local M = {
  "uloco/bluloco.nvim",
  dependencies = {
    "rktjmp/lush.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "bluloco-dark"
end

return M
