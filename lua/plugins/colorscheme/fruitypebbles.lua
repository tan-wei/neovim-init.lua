---@type LazyPluginSpec
local M = {
  "BoilingSoup/fruitypebbles.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "fruitypebbles"
end

return M
