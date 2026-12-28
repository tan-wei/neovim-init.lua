---@type LazyPluginSpec
local M = {
  "jaimeibanezrivera/zj-theme",
  lazy = false,
  cond = function()
    return require("util.client").is_zellij() and require("util.provider").executable_exist "zellij"
  end,
  opts = {},
}

return M
