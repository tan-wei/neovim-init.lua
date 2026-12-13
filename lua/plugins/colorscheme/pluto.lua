---@type LazyPluginSpec
local M = {
  "carldaws/pluto.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "pluto"
end

return M
