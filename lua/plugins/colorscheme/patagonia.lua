---@type LazyPluginSpec
local M = {
  "vishnupeas/patagonia.nvim",
  lazy = true,
}

M.init = function()
  local available_colorschemes = vim.g.available_colorschemes or {}
  table.insert(available_colorschemes, "patagonia")
  vim.g.available_colorschemes = available_colorschemes
end

return M
