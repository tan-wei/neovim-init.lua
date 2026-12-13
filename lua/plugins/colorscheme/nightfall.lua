---@type LazyPluginSpec
local M = {
  "2giosangmitom/nightfall.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "deeper-night",
    "maron",
    "nightfall",
  }
end

return M
