---@type LazyPluginSpec
local M = {
  "vishnupeas/patagonia.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "patagonia"
end

return M
