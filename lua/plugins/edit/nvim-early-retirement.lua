---@type LazyPluginSpec
local M = {
  "chrisgrieser/nvim-early-retirement",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  retirementAgeMins = 120,
  ignoredFiletypes = require("util.filetypes").ui_exclude(),
  ignoreFilenamePattern = "",
  ignoreAltFile = true,
  minimumBufferNum = 1,
  ignoreUnsavedChangesBufs = true,
  ignoreSpecialBuftypes = true,
  ignoreVisibleBufs = true,
  ignoreUnloadedBufs = false,
  notificationOnAutoClose = true,
  deleteBufferWhenFileDeleted = false,
  deleteFunction = nil,
}

return M
