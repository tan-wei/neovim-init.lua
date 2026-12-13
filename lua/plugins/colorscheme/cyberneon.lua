---@type LazyPluginSpec
local M = {
  "followLemmi/cyberneon.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cyberneon"
end

return M
