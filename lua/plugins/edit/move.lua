---@type LazyPluginSpec
local M = {
  "fedepujol/move.nvim",
  cmd = { "MoveLine", "MoveHChar", "MoveWord", "MoveBlock", "MoveHBlock" },
}

M.config = true

return M
