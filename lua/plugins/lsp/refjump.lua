---@type LazyPluginSpec
local M = {
  "mawkler/refjump.nvim",
  lazy = true,
}

M.opts = {
  keymaps = {
    enable = false,
  },
  integrations = {
    demicolon = {
      enable = true,
    },
  },
}

return M
