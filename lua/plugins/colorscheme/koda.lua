---@type LazyPluginSpec
local M = {
  "oskarnurm/koda.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "koda"
end

return M
