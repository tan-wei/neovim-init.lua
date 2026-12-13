---@type LazyPluginSpec
local M = {
  "ribru17/bamboo.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "bamboo"
end

return M
