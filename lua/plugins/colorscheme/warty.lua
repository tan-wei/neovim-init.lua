---@type LazyPluginSpec
local M = {
  "itsfoss/warty.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "warty"
end

M.config = true

return M
