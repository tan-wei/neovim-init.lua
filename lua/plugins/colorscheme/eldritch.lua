---@type LazyPluginSpec
local M = {
  "eldritch-theme/eldritch.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "eldritch"
end

M.opts = {}

return M
