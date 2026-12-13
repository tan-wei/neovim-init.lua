---@type LazyPluginSpec
local M = {
  "luisiacc/gruvbox-baby",
  lazy = true,
}

M.init = function()
  vim.g.gruvbox_baby_background_color = "dark"
  require("util.colorschemes").register "gruvbox-baby"
end

return M
