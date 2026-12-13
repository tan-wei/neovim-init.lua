---@type LazyPluginSpec
local M = {
  "antonk52/lake.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "lake"
end

return M
