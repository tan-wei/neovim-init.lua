---@type LazyPluginSpec
local M = {
  "ellisonleao/dotenv.nvim",
  cmd = { "Dotenv", "DotenvGet" },
}

M.config = function()
  require("dotenv").setup {
    -- Keep manual-only so startup does not mutate `vim.env`, matching
    -- `ecolog2.nvim`'s `vim_env = false` policy while preserving `:Dotenv`.
    enable_on_load = false,
    verbose = false,
  }
end

return M
