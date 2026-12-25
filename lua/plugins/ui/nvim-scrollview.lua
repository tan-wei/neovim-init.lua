---@type LazyPluginSpec
local M = {
  "dstein64/nvim-scrollview",
  event = { "BufReadPost", "BufNewFile" },
}

M.config = function()
  require("scrollview").setup {
    excluded_filetypes = {
      "alpha",
      "snacks_dashboard",
      "NvimTree",
      "Outline",
      "lazy",
      "mason",
      "checkhealth",
      "noice",
      "notify",
      "toggleterm",
      "qf",
      "help",
      "atone",
      "undotree",
      "fugitive",
      "neogit",
      "trouble",
      "fzf",
      "fzflua_backdrop",
      "dapui_breakpoints",
      "dapui_stacks",
      "dapui_scopes",
      "dapui_console",
      "dapui_watches",
    },
    current_only = true,
    signs_on_startup = {
      "changelist",
      "conflicts",
      -- "cursor", -- NOTE: Quite slow
      "diagnostics",
      "folds",
      "latestchange",
      "loclist",
      "marks",
      "quickfix",
      "search",
      -- "spell",
      -- "textwidth",
      -- "trail",
    },
    diagnostics_severities = {
      vim.diagnostic.severity.ERROR,
      vim.diagnostic.severity.WARN,
    },
    mode = "proper",
  }

  require("scrollview.contrib.gitsigns").setup {
    add_priority = 100,
    change_priority = 100,
    delete_priority = 100,
  }
end

return M
