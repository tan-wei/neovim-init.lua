---@type LazyPluginSpec
local M = {
  "chentoast/marks.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  default_mappings = false,
  builtin_marks = { ".", "<", ">", "^" },
  cyclic = true,
  force_write_shada = false,
  refresh_interval = 250,
  sign_priority = { lower = 10, upper = 15, builtin = 8, bookmark = 20 },
  excluded_filetypes = {
    "NvimTree",
    "qf",
    "help",
    "Outline",
    "toggleterm",
    "lazy",
    "mason",
    "alpha",
    "snacks_dashboard",
    "checkhealth",
    "noice",
    "notify",
    "fugitive",
    "neogit",
    "undotree",
    "trouble",
    "fzf",
    "fzflua_backdrop",
    "dapui_breakpoints",
    "dapui_stacks",
    "dapui_scopes",
    "dapui_console",
    "dapui_watches",
  },
  excluded_buftypes = {
    "nofile",
    "prompt",
    "popup",
  },
  bookmark_0 = {
    sign = "⚑",
    virt_text = "Bookmark",
    annotate = true,
  },
  mappings = {},
}

return M
