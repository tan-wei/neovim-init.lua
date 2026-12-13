---@type LazyPluginSpec
local M = {
  "oxfist/night-owl.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "night-owl"
end

M.config = true

return M
