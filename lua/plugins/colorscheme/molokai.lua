---@type LazyPluginSpec
local M = {
  "UtkarshVerma/molokai.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "molokai"
end

return M
