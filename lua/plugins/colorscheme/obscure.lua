---@type LazyPluginSpec
local M = {
  "mikovskii/obscure.nvim",
  lazy = true,
}

M.config = true

M.init = function()
  require("util.colorschemes").register "obscure"
end

return M
