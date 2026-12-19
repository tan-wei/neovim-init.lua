---@type LazyPluginSpec
local M = {
  "inkarkat/vim-mark",
  dependencies = {
    "inkarkat/vim-ingo-library",
  },
  cmd = { "Mark", "MarkClear", "MarkName", "MarkSave", "MarkLoad" },
}

M.init = function()
  vim.g.mw_no_mappings = 1
end

return M
