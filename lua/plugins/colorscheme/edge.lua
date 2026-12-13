---@type LazyPluginSpec
local M = {
  "sainnhe/edge",
  lazy = true,
}

M.init = function()
  vim.g.edge_style = "aura"
  require("util.colorschemes").register "edge"
end

return M
