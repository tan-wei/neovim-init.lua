---@type LazyPluginSpec
local M = {
  "loctvl842/monokai-pro.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "monokai-pro"
end

M.config = function()
  require("monokai-pro").setup()
end

return M
