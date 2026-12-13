---@type LazyPluginSpec
local M = {
  "ricardoraposo/nightwolf.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "nightwolf-black",
    "nightwolf-gray",
    "nightwolf-dark-gray",
    "nightwolf-dark-blue",
  }
end

M.config = true

return M
