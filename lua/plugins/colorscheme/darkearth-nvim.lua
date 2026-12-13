---@type LazyPluginSpec
local M = {
  "ptdewey/darkearth-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "darkearth"
end

return M
