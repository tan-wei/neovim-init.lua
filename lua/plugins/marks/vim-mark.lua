---@type LazyPluginSpec
local M = {
  "inkarkat/vim-mark",
  dependencies = {
    "inkarkat/vim-ingo-library",
  },
  cmd = { "Mark", "MarkClear", "MarkName", "MarkSave", "MarkLoad" },
}

return M
