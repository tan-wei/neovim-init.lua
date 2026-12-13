---@type LazyPluginSpec
local M = {
  "sainnhe/gruvbox-material",
  lazy = true,
}

M.init = function()
  vim.g.gruvbox_material_background = "soft"
  require("util.colorschemes").register "gruvbox-material"
end

return M
