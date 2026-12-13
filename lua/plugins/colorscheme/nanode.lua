---@type LazyPluginSpec
local M = {
  "KijitoraFinch/nanode.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nanode"
end

M.config = true

return M
