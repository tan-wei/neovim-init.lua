---@type LazyPluginSpec
local M = {
  "rockerBOO/boo-colorscheme-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "boo",
    "sunset_cloud",
    "radioactive_waste",
    "forest_stream",
    "crimson_moonlight",
  }
end

return M
