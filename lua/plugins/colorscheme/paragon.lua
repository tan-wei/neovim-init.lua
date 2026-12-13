---@type LazyPluginSpec
local M = {
  "nnavales/paragon",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "paragon"
end

M.config = true

return M
