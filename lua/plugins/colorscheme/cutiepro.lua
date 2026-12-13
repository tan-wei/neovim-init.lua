---@type LazyPluginSpec
local M = {
  "ryanjayleyva/cutiepro.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cutiepro"
end

M.config = true

return M
