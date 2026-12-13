---@type LazyPluginSpec
local M = {
  "smit4k/shale.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "shale"
end

M.config = true

return M
