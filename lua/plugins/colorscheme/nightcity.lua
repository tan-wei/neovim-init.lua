---@type LazyPluginSpec
local M = {
  "cryptomilk/nightcity.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nightcity"
end

return M
