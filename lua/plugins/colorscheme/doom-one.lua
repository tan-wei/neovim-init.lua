---@type LazyPluginSpec
local M = {
  "NTBBloodbath/doom-one.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "doom-one"
end

return M
