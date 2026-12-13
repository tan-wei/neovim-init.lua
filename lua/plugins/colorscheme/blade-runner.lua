---@type LazyPluginSpec
local M = {
  "alibi85/blade-runner.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "blade-runner"
end

return M
