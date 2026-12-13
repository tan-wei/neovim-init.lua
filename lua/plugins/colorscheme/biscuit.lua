---@type LazyPluginSpec
local M = {
  "Biscuit-Theme/nvim",
  name = "biscuit",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "biscuit"
end

return M
