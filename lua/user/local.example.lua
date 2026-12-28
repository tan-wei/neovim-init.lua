-- Machine-local Neovim configuration template.
-- Copy this file to `lua/user/local.lua` (gitignored) to customize a machine
-- without dirtying the repository.
--
-- Alternatively, set `NVIM_PROFILE=minimum|medium|full` in your shell, or run
-- `:ProfileSet <minimum|medium|full>` inside Neovim.

return {
  -- Feature tier:
  --   "full"    -> everything enabled (default when lua/user/local.lua is absent)
  --   "medium"  -> full dev workflow (LSP, blink.cmp, Treesitter, Git/JJ, DAP,
  --                Neotest, Overseer, ToggleTerm), disables animations/redraw/
  --                heavy background pollers/media and trims colorschemes to 15
  --   "minimum" -> ultra-lightweight for weak machines/servers: disables LSP,
  --                Mason, Treesitter plugins, and all animations; keeps minimal
  --                buffer+path completion, core editing, fzf-lua, oil/nvim-tree,
  --                gitsigns, toggleterm, and 6 classic colorschemes
  profile = "full",

  -- Optional per-machine plugin overrides using "<dir>/<filename-without-.lua>":
  -- extra_plugins = { "lsp/nvim-lspconfig", "ui/noice" },
  -- disabled_plugins = { "tool/copilot", "lsp/ecolog2" },

  -- Optional overrides for any field in `lua/user/config.lua`:
  -- indent_scope_mode = "scope",
  -- dashboard_open_nvim_tree = false,
  -- completion_engine = "blink",
}
