---@type LazyPluginSpec
local M = {
  "EdenEast/nightfox.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "carbonfox",
    "duskfox",
    "nightfox",
    "nordfox",
    "terafox",
  }
end

return M
