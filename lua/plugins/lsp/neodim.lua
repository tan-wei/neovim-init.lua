---@type LazyPluginSpec
local M = {
  -- "zbirenbaum/neodim",
  "ALVAROPING1/neodim", -- maintainance fork
  branch = "fix-nvim-0.11",
  event = "LspAttach",
}

M.config = function()
  require("neodim").setup {
    refresh_delay = 75,
    alpha = 0.75,
    blend_color = "#000000",
    hide = {
      underline = true,
      virtual_text = true,
      signs = true,
    },
    regex = {
      "[uU]nused",
      "[nN]ever [rR]ead",
      "[nN]ot [rR]ead",
    },
    priority = 128,
    disable = {
      "NvimTree",
      "Outline",
      "qf",
      "help",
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
end

return M
