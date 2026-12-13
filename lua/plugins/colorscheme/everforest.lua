---@type LazyPluginSpec
local M = {
  "sainnhe/everforest",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "everforest"
end

return M
