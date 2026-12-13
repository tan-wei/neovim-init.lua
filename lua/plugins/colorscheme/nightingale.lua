---@type LazyPluginSpec
local M = {
  "xeind/nightingale.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nightingale"
end

M.config = true

return M
