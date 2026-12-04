---@type LazyPluginSpec
local M = {
  "alibi85/blade-runner.nvim",
  lazy = true,
}

M.init = function()
  local available_colorschemes = vim.g.available_colorschemes or {}
  table.insert(available_colorschemes, "blade-runner")
  vim.g.available_colorschemes = available_colorschemes
end

return M
