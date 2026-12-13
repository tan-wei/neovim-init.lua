---@type LazyPluginSpec
local M = {
  "Vallen217/eidolon.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "eidolon"
end

return M
