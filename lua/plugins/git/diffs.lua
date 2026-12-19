---@type LazyPluginSpec
local M = {
  "barrettruth/diffs.nvim",
  lazy = false, -- NOTE: diffs.nvim lazy-loads itself
}

M.init = function()
  vim.g.diffs = {
    integrations = {
      fugitive = true,
      neogit = true,
      neojj = false,
      gitsigns = true,
    },
    -- Conflict mappings are dynamically attached by diffs.nvim only in buffers
    -- containing Git merge conflict markers, so they stay scoped here.
    conflict = {
      keymaps = {
        ours = "co",
        theirs = "ct",
        both = "cb",
        none = "c0",
        next = "]x",
        prev = "[x",
      },
    },
  }
end

return M
