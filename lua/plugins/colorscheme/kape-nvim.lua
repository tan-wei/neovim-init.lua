---@type LazyPluginSpec
local M = {
  "kape-theme/nvim",
  name = "kape-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "kape"
end

return M
