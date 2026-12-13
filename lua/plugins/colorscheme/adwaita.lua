---@type LazyPluginSpec
local M = {
  "Mofiqul/adwaita.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "adwaita"
end

return M
