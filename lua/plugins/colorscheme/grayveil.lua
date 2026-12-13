---@type LazyPluginSpec
local M = {
  "zw-ou/grayveil.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "emberveil"
end

M.config = true

return M
