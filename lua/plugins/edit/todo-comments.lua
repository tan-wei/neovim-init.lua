---@type LazyPluginSpec
local M = {
  "folke/todo-comments.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  event = { "BufReadPost", "BufNewFile" },
  cmd = { "TodoTrouble", "TodoFzfLua", "TodoQuickFix", "TodoLocList" },
}

M.opts = {
  keywords = {
    FIX = {
      icon = " ",
      color = "error",
      alt = { "FIXME", "BUG", "FIXIT", "ISSUE" },
    },
    TODO = { icon = " ", color = "info" },
    HACK = { icon = " ", color = "warning" },
    WARN = { icon = " ", color = "warning", alt = { "WARNING", "XXX" } },
    PERF = { icon = "󰅒 ", alt = { "OPTIM", "PERFORMANCE", "OPTIMIZE" } },
    NOTE = { icon = "󰍨 ", color = "hint", alt = { "INFO" } },
    TEST = { icon = "⏲ ", color = "test", alt = { "TESTING", "PASSED", "FAILED" } },
    SEE = { icon = " ", color = "info", alt = { "REF" } },
  },
  highlight = {
    exclude = {},
  },
  search = {
    pattern = [[\b(KEYWORDS):+]],
  },
}

return M
