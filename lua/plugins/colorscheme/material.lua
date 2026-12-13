---@type LazyPluginSpec
local M = {
  "marko-cerovac/material.nvim",
  lazy = true,
}

M.init = function()
  vim.g.material_style = "deep ocean"
  require("util.colorschemes").register "material"
end

return M
