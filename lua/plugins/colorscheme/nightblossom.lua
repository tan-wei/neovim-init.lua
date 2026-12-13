---@type LazyPluginSpec
local M = {
  "rijulpaul/nightblossom.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nightblossom"
end

return M
