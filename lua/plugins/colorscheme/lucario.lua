---@type LazyPluginSpec
local M = {
  "raphamorim/lucario",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "lucario"
end

return M
