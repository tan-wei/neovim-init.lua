---@type LazyPluginSpec
local M = {
  "AckslD/muren.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  cmd = { "MurenToggle", "MurenOpen", "MurenClose", "MurenFresh", "MurenUnique" },
}

M.config = true

return M
