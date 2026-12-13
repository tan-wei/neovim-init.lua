---@type LazyPluginSpec
local M = {
  "github-main-user/lytmode.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "lytmode"
end

M.config = function()
  require("lytmode").setup()
end

return M
