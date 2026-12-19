local fn = vim.fn

-- Automatically install lazy.nvim
local install_path = fn.stdpath "data" .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(install_path) then
  vim.fn.system {
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", -- latest stable release
    install_path,
  }
end
vim.opt.rtp:prepend(install_path)

---@type LazySpec[]
local spec = {
  { import = "plugins.buffer" },
  { import = "plugins.c++" },
  { import = "plugins.cmp" },
  { import = "plugins.code-runner" },
  { import = "plugins.color" },
  { import = "plugins.colorscheme" },
  { import = "plugins.config" },
  { import = "plugins.csv" },
  { import = "plugins.dap" },
  { import = "plugins.edit" },
  { import = "plugins.filesystem" },
  { import = "plugins.formatter" },
  { import = "plugins.general" },
  { import = "plugins.git" },
  { import = "plugins.indent" },
  { import = "plugins.keymap" },
  { import = "plugins.latex" },
  { import = "plugins.linter" },
  { import = "plugins.log" },
  { import = "plugins.lsp" },
  { import = "plugins.markdown" },
  { import = "plugins.marks" },
  { import = "plugins.media" },
  { import = "plugins.miscellaneous" },
  { import = "plugins.motion" },
  { import = "plugins.project" },
  { import = "plugins.python" },
  { import = "plugins.quickfix" },
  { import = "plugins.refactor" },
  { import = "plugins.register" },
  { import = "plugins.rust" },
  { import = "plugins.search" },
  { import = "plugins.snippet" },
  { import = "plugins.statusline" },
  { import = "plugins.task" },
  { import = "plugins.terminal" },
  { import = "plugins.test" },
  { import = "plugins.tool" },
  { import = "plugins.treesitter" },
  { import = "plugins.typst" },
  { import = "plugins.ui" },
  { import = "plugins.window" },
}

---@type LazyConfig
local opts = {
  spec = spec,
  concurrency = 16,
  change_detection = {
    enabled = false,
  },
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip",
        "netrwPlugin",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
}

require("lazy").setup(opts)
