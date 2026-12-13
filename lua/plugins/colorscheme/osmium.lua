---@type LazyPluginSpec
local M = {
  "IroncladDev/osmium",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "osmium"
end

M.config = true

return M
