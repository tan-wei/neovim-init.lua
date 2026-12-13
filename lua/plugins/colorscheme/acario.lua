---@type LazyPluginSpec
local M = {
  "0x-ximon/acario.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "acario_dark"
end

return M
