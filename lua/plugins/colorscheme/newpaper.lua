---@type LazyPluginSpec
local M = {
  "yorik1984/newpaper.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "newpaper"
end

M.config = function()
  require("newpaper").setup {
    style = "dark",
  }
end

return M
