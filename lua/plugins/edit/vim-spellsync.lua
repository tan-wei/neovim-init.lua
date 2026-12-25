---@type LazyPluginSpec
local M = {
  "micarmst/vim-spellsync",
  event = { "BufReadPost", "BufNewFile" },
  cmd = "SpellSync",
}

M.init = function()
  vim.g.spellsync_run_at_startup = 0
  vim.g.spellsync_enable_git_union_merge = 1
  vim.g.spellsync_enable_git_ignore = 1
end

M.config = function()
  vim.cmd "silent! SpellSync"
end

return M
