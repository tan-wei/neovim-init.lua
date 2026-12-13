---@type LazyPluginSpec
local M = {
  "T-b-t-nchos/Aquavium.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "Aquavium"
end

M.config = true

return M
