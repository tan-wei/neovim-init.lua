---@type LazyPluginSpec
local M = {
  "m-demare/hlargs.nvim",
  event = "LspAttach",
}

M.config = function()
  local excluded_filetypes = {
    "qf",
    "help",
    "fzf",
    "fzflua_backdrop",
    "lazy",
    "mason",
    "checkhealth",
    "noice",
    "notify",
    "NvimTree",
    "Outline",
    "toggleterm",
    "fugitive",
    "neogit",
    "atone",
    "undotree",
    "alpha",
    "snacks_dashboard",
    "trouble",
    "dapui_breakpoints",
    "dapui_stacks",
    "dapui_scopes",
    "dapui_console",
    "dapui_watches",
  }

  require("hlargs").setup {
    use_colorpalette = true,
    sequential_colorpalette = false,
    colorpalette = {
      { link = "@variable.parameter" },
      { link = "Function" },
      { link = "Type" },
      { link = "Keyword" },
      { link = "Constant" },
      { link = "String" },
      { link = "Special" },
      { link = "PreProc" },
    },
    excluded_filetypes = excluded_filetypes,
    disable = function(lang, bufnr) -- If changed, `excluded_filetypes` will be ignored
      return vim.tbl_contains(excluded_filetypes, lang)
    end,
    paint_arg_declarations = true,
    paint_arg_usages = true,
    paint_catch_blocks = {
      declarations = true,
      usages = true,
    },
    extras = {
      named_parameters = { link = "@variable.parameter" },
      unused_args = {
        link = "DiagnosticUnnecessary",
      },
    },
    hl_priority = 115,
    excluded_argnames = {
      declarations = {},
      usages = {
        python = { "self", "cls" },
        lua = { "self" },
        rust = { "self" },
      },
    },
    performance = {
      parse_delay = 1,
      slow_parse_delay = 50,
      max_iterations = 400,
      max_concurrent_partial_parses = 30,
      debounce = {
        partial_parse = 3,
        partial_insert_mode = 100,
        total_parse = 700,
        slow_parse = 5000,
      },
    },
  }
end

return M
