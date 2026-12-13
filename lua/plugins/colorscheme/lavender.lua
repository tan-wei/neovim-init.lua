---@type LazyPluginSpec
local M = {
  url = "https://codeberg.org/jthvai/lavender.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "lavender"
end

return M
