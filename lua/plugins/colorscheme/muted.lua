---@type LazyPluginSpec
local M = {
  "pisgahk/muted.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "muted"
end

return M
