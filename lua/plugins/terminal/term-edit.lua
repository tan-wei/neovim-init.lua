---@type LazyPluginSpec
local M = {
  "chomosuke/term-edit.nvim",
  event = "TermOpen",
  version = "1.*",
  opts = {
    -- Lua patterns (UTF-8 multi-byte chars like `❯` must be separate entries, not inside `[...]`)
    prompt_end = { "❯ ", "%$ ", "%% ", "# ", "> " },
  },
}

return M
