---@type LazyPluginSpec
local M = {
  "ricardoraposo/bonsai.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "bonsai"
end

M.config = true

return M
