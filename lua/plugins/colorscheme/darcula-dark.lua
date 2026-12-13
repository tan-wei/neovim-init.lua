---@type LazyPluginSpec
local M = {
  "xiantang/darcula-dark.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "darcula-dark"
end

return M
