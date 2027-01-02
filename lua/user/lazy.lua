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

local plugin_dirs = {
  "buffer",
  "c++",
  "cmp",
  "code-runner",
  "color",
  "colorscheme",
  "config",
  "csv",
  "dap",
  "edit",
  "filesystem",
  "formatter",
  "general",
  "git",
  "indent",
  "keymap",
  "latex",
  "linter",
  "log",
  "lsp",
  "markdown",
  "marks",
  "media",
  "miscellaneous",
  "motion",
  "project",
  "python",
  "quickfix",
  "refactor",
  "register",
  "rust",
  "search",
  "snippet",
  "statusline",
  "task",
  "terminal",
  "test",
  "tool",
  "treesitter",
  "typst",
  "ui",
  "window",
}

---@type LazySpec[]
local spec = require("user.profile").build_lazy_specs(plugin_dirs)

---@type LazyConfig
local opts = {
  spec = spec,
  concurrency = 16,
  ui = {
    border = "rounded",
  },
  install = {
    missing = not vim.g.bootstrap_skip_lazy_install,
  },
  rocks = {
    enabled = not require("user.profile").is_minimum(),
  },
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
