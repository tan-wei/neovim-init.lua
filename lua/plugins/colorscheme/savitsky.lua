---@type LazyPluginSpec
local M = {
  "samesense/savitsky.nvim",
  dependencies = {
    "catppuccin/nvim",
  },
  -- Invoked on demand via `:SavitskyLoad <name>` / `:SavitskyList` (overrides
  -- `catppuccin-mocha` in-place when loaded, so it is intentionally not
  -- registered in `util.colorschemes` and stays idle until called).
  cmd = { "SavitskyLoad", "SavitskyList" },
}

return M
