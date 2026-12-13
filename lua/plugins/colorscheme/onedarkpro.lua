---@type LazyPluginSpec
local M = {
  "olimorris/onedarkpro.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "onedark_dark",
    "onedark_vivid",
  }
end

return M
