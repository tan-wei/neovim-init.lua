---@type LazyPluginSpec
local M = {
  "pappasam/papercolor-theme-slim",
  lazy = true,
}

M.init = function()
  vim.g.one_allow_italics = 1
  require("util.colorschemes").register "PaperColorSlim"
end

return M
