---@type LazyPluginSpec
local M = {
  "yuttie/hydrangea-vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "hydrangea"
end

return M
