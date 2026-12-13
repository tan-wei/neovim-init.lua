---@type LazyPluginSpec
local M = {
  "wuelnerdotexe/vim-enfocado",
  lazy = true,
}

M.init = function()
  vim.g.enfocado_style = "neon"
  vim.g.enfocado_plugins = { "all" }
  require("util.colorschemes").register "enfocado"
end

return M
