---@type LazyPluginSpec
local M = {
  "ankushbhagats/pastel.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "pastel"
end

M.config = true

return M
