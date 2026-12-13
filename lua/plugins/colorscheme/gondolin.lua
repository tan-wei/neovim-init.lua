---@type LazyPluginSpec
local M = {
  "wunki/gondolin.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "gondolin"
end

M.config = true

return M
