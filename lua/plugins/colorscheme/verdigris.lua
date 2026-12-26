---@type LazyPluginSpec
local M = {
  "nolanmccleary/verdigris.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "verdigris"
end

return M
