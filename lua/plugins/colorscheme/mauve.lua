---@type LazyPluginSpec
local M = {
  "Yahddyyp/mauve.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "mauve"
end

return M
