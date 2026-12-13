---@type LazyPluginSpec
local M = {
  "dgrco/deepwater.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "deepwater"
end

return M
