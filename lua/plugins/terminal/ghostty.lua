---@type LazyPluginSpec
local M = {
  "isak102/ghostty.nvim",
  ft = "ghostty",
  cond = function()
    return require("util.provider").executable_exist "ghostty"
  end,
  opts = {},
}

return M
