---@type LazyPluginSpec
local M = {
  "bakageddy/alduin.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "alduin"
end

M.config = true

return M
