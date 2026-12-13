---@type LazyPluginSpec
local M = {
  "pmouraguedes/neodarcula.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "neodarcula"
end

M.config = true

return M
