---@type LazyPluginSpec
local M = {
  "saran13raj/wheat-fox.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "wheat-fox"
end

M.config = true

return M
