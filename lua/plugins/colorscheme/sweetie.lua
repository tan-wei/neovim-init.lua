---@type LazyPluginSpec
local M = {
  "NTBBloodbath/sweetie.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "sweetie"
end

return M
