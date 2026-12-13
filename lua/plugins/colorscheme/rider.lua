---@type LazyPluginSpec
local M = {
  "tomstolarczuk/rider.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "rider"
end

M.config = true

return M
