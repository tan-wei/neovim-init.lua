---@type LazyPluginSpec
local M = {
  "samharju/serene.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "serene"
end

return M
