---@type LazyPluginSpec
local M = {
  "sedgholm/terracotta.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "terracotta"
end

return M
