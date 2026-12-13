---@type LazyPluginSpec
local M = {
  "ernesxavier/biomes.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "biomes-deep_dark",
    "biomes-end",
    "biomes-nether",
  }
end

return M
