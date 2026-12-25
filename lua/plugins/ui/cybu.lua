---@type LazyPluginSpec
local M = {
  "ghillb/cybu.nvim",
  dependencies = {
    "nvim-tree/nvim-web-devicons",
    "nvim-lua/plenary.nvim",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  exclude = {
    "fugitive",
    "qf",
    "help",
    "NvimTree",
    "Outline",
    "toggleterm",
    "lazy",
    "mason",
    "alpha",
    "snacks_dashboard",
    "checkhealth",
    "noice",
    "notify",
    "neogit",
    "atone",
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
}

return M
