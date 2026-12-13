---@type LazyPluginSpec
local M = {
  "gnfisher/tomorrow-night-blue.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tomorrow-night-blue"
end

M.config = true

return M
