---@type LazyPluginSpec
local M = {
  "rebelot/kanagawa.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "kanagawa",
    "kanagawa-wave",
    "kanagawa-dragon",
  }
end

return M
