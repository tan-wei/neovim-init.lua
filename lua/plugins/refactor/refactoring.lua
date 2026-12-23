---@type LazyPluginSpec
local M = {
  "ThePrimeagen/refactoring.nvim",
  cmd = "Refactor",
}

M.opts = {
  refactor = {
    extract_var = {
      code_generation = {
        variable_declaration = {
          cpp = function(opts)
            return ("auto %s = %s;"):format(opts.name, opts.value)
          end,
        },
      },
    },
  },
}

M.config = function(_, opts)
  require("refactoring").setup(opts)
end

return M
