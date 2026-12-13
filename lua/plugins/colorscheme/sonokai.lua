---@type LazyPluginSpec
local M = {
  "sainnhe/sonokai",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "sonokai"
end

return M
