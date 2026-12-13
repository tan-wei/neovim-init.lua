---@type LazyPluginSpec
local M = {
  "ikelaiah/nebula-drift-omega",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nebula-drift-omega"
end

return M
