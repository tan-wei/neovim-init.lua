---@type LazyPluginSpec
local M = {
  "anhari/zorn.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "zorn-dark",
    "zorn-blue",
    "zorn-umber",
    "zorn-plum",
  }
end

return M
