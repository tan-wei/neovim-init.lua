---@type LazyPluginSpec
local M = {
  "micarmst/vim-spellsync",
  event = { "BufReadPost", "BufNewFile" },
  cmd = "SpellSync",
}

M.init = function()
  vim.g.spellsync_run_at_startup = 0
  -- Repo `spell/.gitattributes` and `spell/.gitignore` are already tracked.
  -- Leaving these enabled makes vim-spellsync attempt `writefile()` inside
  -- every `spell/` directory on `runtimepath` (including read-only system
  -- `/usr/share/nvim/runtime/spell/`), setting `v:errmsg` to E482 on load.
  vim.g.spellsync_enable_git_union_merge = 0
  vim.g.spellsync_enable_git_ignore = 0
end

M.config = function()
  vim.cmd "silent! SpellSync"
end

return M
