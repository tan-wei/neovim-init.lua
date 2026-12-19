---@type LazyPluginSpec
local M = {
  "chrisgrieser/nvim-spider",
  lazy = true,
}

M.opts = {
  skipInsignificantPunctuation = true,
  subwordMovement = true,
  consistentOperatorPending = false,
}

M.keys = require("user.keymap.registry").lazy_keys "nvim-spider"

return M
