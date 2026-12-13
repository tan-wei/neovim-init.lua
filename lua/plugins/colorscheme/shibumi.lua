---@type LazyPluginSpec
local M = {
  "darianmorat/shibumi.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "shibumi"
end

M.config = true

return M
