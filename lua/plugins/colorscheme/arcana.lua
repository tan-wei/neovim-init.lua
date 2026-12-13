---@type LazyPluginSpec
local M = {
  "bashful-strix/arcana",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "arcana"
end

return M
