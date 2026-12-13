---@type LazyPluginSpec
local M = {
  "bettervim/yugen.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "yugen"
end

return M
