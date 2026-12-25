---@type LazyPluginSpec
local M = {
  "sQVe/sort.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  delimiters = {
    ",",
    "|",
    ";",
    ":",
    "s", -- Space
    "t", -- Tab
  },
  mappings = {
    operator = "go",
    textobject = {
      inner = "iO",
      around = "aO",
    },
    motion = false,
  },
}

return M
