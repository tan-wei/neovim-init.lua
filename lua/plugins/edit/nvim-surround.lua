---@type LazyPluginSpec
local M = {
  "kylechui/nvim-surround",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    "nvim-treesitter/nvim-treesitter-textobjects",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.init = function()
  -- disable netrw at the very start of our init.lua
  vim.g.loaded_netrw = 1
  vim.g.loaded_netrwPlugin = 1
  -- Manage nvim-surround mappings explicitly in lua/user/keymap/plain.lua
  -- (and keep visual `gS` free for mini.splitjoin).
  vim.g.nvim_surround_no_mappings = true
end

M.config = true

return M
