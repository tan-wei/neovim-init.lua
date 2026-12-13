---@type LazyPluginSpec
local M = {
  "mryodo/rwth.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "rwth-dark"
end

M.config = true

return M
