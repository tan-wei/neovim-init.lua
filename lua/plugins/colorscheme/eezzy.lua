---@type LazyPluginSpec
local M = {
  "ashish2508/Eezzy.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "Eezzy"
end

M.config = function()
  require("Eezzy").setup {}
end

return M
