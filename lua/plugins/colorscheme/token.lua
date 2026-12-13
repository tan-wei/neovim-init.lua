---@type LazyPluginSpec
local M = {
  "ThorstenRhau/token",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "token"
end

return M
