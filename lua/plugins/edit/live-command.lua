---@type LazyPluginSpec
local M = {
  "smjonas/live-command.nvim",
  main = "live-command",
  cmd = { "Preview", "Norm" },
  opts = {
    commands = {
      Norm = { cmd = "norm" },
    },
  },
}

return M
