---@type LazyPluginSpec
local M = {
  "Everblush/nvim",
  name = "everblush",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "everblush"
end

return M
