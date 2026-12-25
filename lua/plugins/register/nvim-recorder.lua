---@type LazyPluginSpec
local M = {
  "chrisgrieser/nvim-recorder",
  dependencies = {
    "rcarriga/nvim-notify",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  slots = { "a", "b", "c", "d", "e", "f" },
  dynamicSlots = "rotate",
  mapping = {
    startStopRecording = "q",
    playMacro = "Q",
    switchSlot = "<C-q>",
    editMacro = "cq",
    yankMacro = "yq",
    deleteAllMacros = "dq",
    addBreakPoint = "##",
  },
  clear = true,
}

return M
