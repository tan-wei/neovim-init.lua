---@type LazyPluginSpec
local M = {
  "oxidescheme/nvim",
  name = "oxide.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "oxide"
end

M.config = true

return M
