---@type LazyPluginSpec
local M = {
  "aadielpr/bono.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "bono"
end

M.opts = {
  variant = "espresso",
}

return M
