---@type LazyPluginSpec
local M = {
  "harehare/tarn-theme",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tarn"
end

return M
