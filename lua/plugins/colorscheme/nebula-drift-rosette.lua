---@type LazyPluginSpec
local M = {
  "ikelaiah/nebula-drift-rosette",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nebula-drift-rosette"
end

return M
