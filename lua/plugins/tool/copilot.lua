---@type LazyPluginSpec
local M = {
  "zbirenbaum/copilot.lua",
  -- Temporarily disabled; flip to `true` to re-enable Copilot across blink.cmp and nvim-cmp.
  enabled = false,
  cmd = "Copilot",
}

M.config = function()
  require("copilot").setup {
    suggestion = { enabled = false },
    panel = { enabled = false },
  }
end

return M
