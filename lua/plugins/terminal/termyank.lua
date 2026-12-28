---@type LazyPluginSpec
local M = {
  "hawknewton/termyank.nvim",
  event = { "TermOpen", "TermEnter" },
  cmd = { "TermYankOn", "TermYankOff", "TermYankToggle" },
  opts = {
    text_objects_span_lines = true,
  },
}

return M
