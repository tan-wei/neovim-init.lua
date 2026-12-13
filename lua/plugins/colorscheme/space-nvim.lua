---@type LazyPluginSpec
local M = {
  "Th3Whit3Wolf/space-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "space-nvim"
end

return M
