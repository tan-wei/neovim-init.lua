---@type LazyPluginSpec
local M = {
  "anAcc22/sakura.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "sakura"
end

return M
