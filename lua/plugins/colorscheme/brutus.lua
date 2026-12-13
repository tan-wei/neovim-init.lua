---@type LazyPluginSpec
local M = {
  "mohseenrm/brutus",
  lazy = true,
}

M.init = function()
  -- Yes, the name is correct
  require("util.colorschemes").register "cobalt-kinetic"
end

return M
