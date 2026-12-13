---@type LazyPluginSpec
local M = {
  "ramojus/mellifluous.nvim",
  lazy = true,
}

M.init = function()
  vim.g.jellybeans_use_term_italics = 1

  require("util.colorschemes").register "mellifluous"
end

return M
