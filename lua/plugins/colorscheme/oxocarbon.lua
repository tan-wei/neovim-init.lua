---@type LazyPluginSpec
local M = {
  "nyoom-engineering/oxocarbon.nvim",
  lazy = true,
  build = false,
}

M.init = function()
  require("util.colorschemes").register "oxocarbon"
end

return M
