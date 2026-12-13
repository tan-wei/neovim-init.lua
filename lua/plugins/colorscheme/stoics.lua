---@type LazyPluginSpec
local M = {
  "mtendekuyokwa/stoics.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "stoics"
end

return M
