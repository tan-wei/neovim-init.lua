---@type LazyPluginSpec
local M = {
  "gen740/SmoothCursor.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.config = function()
  require("smoothcursor").setup {
    fancy = {
      enable = true,
    },
    disabled_filetypes = {
      "lazy",
      "NvimTree",
      "qf",
      "help",
      "Outline",
      "toggleterm",
      "alpha",
      "snacks_dashboard",
      "mason",
      "checkhealth",
      "noice",
      "notify",
      "fugitive",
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
    disable_float_win = true,
  }
end

return M
