---@type LazyPluginSpec
local M = {
  "jaimeibanezrivera/zj-theme",
  lazy = false,
  cond = function()
    return vim.env.ZELLIJ ~= nil and vim.fn.executable "zellij" == 1
  end,
  opts = {},
}

return M
