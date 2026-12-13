---@type LazyPluginSpec
local M = {
  "aktersnurra/no-clown-fiesta.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "no-clown-fiesta"
end

return M
