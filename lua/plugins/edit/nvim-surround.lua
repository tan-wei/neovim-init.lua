---@type LazyPluginSpec
local M = {
  "kylechui/nvim-surround",
  dependencies = require("user.profile").at_least "medium" and {
    "nvim-treesitter/nvim-treesitter",
    "nvim-treesitter/nvim-treesitter-textobjects",
  } or {},
  event = { "BufReadPost", "BufNewFile" },
}

M.init = function()
  -- Manage nvim-surround mappings explicitly in lua/user/keymap/plain.lua
  -- (and keep visual `gS` free for mini.splitjoin).
  vim.g.nvim_surround_no_mappings = true
end

M.config = true

return M
