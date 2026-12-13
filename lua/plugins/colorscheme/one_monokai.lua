---@type LazyPluginSpec
local M = {
  "cpea2506/one_monokai.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "one_monokai"
end

return M
