---@type LazyPluginSpec
local M = {
  "yorumicolors/yorumi.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "yorumi"
end

return M
