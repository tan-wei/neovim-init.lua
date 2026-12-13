---@type LazyPluginSpec
local M = {
  "pankvitek/bonbon.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "bonbon"
end

return M
