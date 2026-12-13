---@type LazyPluginSpec
local M = {
  "m4xshen/hardtime.nvim",
  dependencies = {
    "MunifTanjim/nui.nvim",
  },
  cmd = "Hardtime",
}

M.opts = {
  disabled_filetypes = {
    qf = true,
    netrw = true,
    NvimTree = true,
    lazy = true,
    mason = true,
    oil = true,
    help = true,
    Outline = true,
    toggleterm = true,
    alpha = true,
    checkhealth = true,
    noice = true,
    notify = true,
    fugitive = true,
    neogit = true,
    atone = true,
    undotree = true,
    trouble = true,
    fzf = true,
    fzflua_backdrop = true,
    dapui_breakpoints = true,
    dapui_stacks = true,
    dapui_scopes = true,
    dapui_console = true,
    dapui_watches = true,
  },
}

return M
