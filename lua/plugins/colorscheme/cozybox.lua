---@type LazyPluginSpec
local M = {
  "harivansh-afk/cozybox.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cozybox"
end

M.opts = {}

return M
